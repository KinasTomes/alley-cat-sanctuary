# Technical Specification — Alley Cat Sanctuary

## 1. Tech Stack & Cấu trúc Thư mục (Rojo + Luau)

Sử dụng **Rojo** để quản lý mã nguồn bằng Git và code trên VS Code, đồng bộ sang Roblox Studio.

* **Ngôn ngữ:** Luau (bật `--!strict` cho toàn bộ ModuleScript).
* **Thư viện cốt lõi (Wally / Vendor):**
  * **ProfileStore** (bản kế nhiệm ProfileService): Quản lý DataStore + Session Locking (bắt buộc để chống dupe khi teleport sang Trading Plaza).
  * **Trove / Janitor:** Dọn dẹp connection/instance khi người chơi rời server hoặc hủy Plot.
  * **Packet / ByteNet (hoặc Remote chuẩn):** Tối ưu băng thông đồng bộ vị trí mèo và trạng thái minigame.

```text
src/
├── shared/                     # ReplicatedStorage.Shared
│   ├── Config/
│   │   ├── Breeds.luau         # Bảng giống mèo, Rarity, Passive, BaseIncome
│   │   ├── Weights.luau        # Bảng hạng cân, Scale, Multiplier
│   │   ├── Mutations.luau      # Đột biến theo thời tiết/event
│   │   ├── Traits.luau         # Nội tại & tỉ lệ Reroll
│   │   ├── Zones.luau          # Điều kiện mở map, bảng RNG từng Zone
│   │   ├── SanctuaryTiers.luau # Cấp Sanctuary, số bát, slot crew, buff
│   │   └── Shop.luau           # Gamepass ID, Dev Product ID, Bait/Furniture
│   ├── Utils/
│   │   ├── WeightedRNG.luau    # Thuật toán roll theo trọng số & Luck
│   │   ├── EconomyMath.luau    # Công thức Income/min, Offline earnings
│   │   └── Format.luau         # Format số (1.2K, 3.5M), cân nặng
│   └── Remotes.luau            # Khai báo tập trung RemoteEvent/RemoteFunction
│
├── server/                     # ServerScriptService.Server
│   ├── Services/
│   │   ├── DataService.luau        # ProfileStore load/save, Offline Progression
│   │   ├── SanctuaryService.luau   # Cấp phát Plot, Lure Bowls, Food Bowl, thu nhập
│   │   ├── WildSpawnService.luau   # Spawn mèo ngoài map, Per-Player Claim
│   │   ├── MinigameService.luau    # Khởi tạo & xác thực phiên Taming/Fishing
│   │   ├── WorldService.luau       # Chu kỳ Ngày/Đêm, Thời tiết, Server Events
│   │   ├── MonetizationService.luau# ProcessReceipt (Dev Products) & Gamepass
│   │   ├── TradeService.luau       # Atomic swap + khóa 3s + Trading Tax (Trading Plaza)
│   │   └── LeaderboardService.luau # OrderedDataStore cập nhật định kỳ
│   └── Main.server.luau
│
└── client/                     # StarterPlayerScripts.Client
    ├── Controllers/
    │   ├── UIController.luau       # HUD, Cat Index, Inventory, Welcome Back popup
    │   ├── MinigameController.luau # UI thanh Bond Bar (Fisch-style), Fishing bar
    │   ├── CatVisualController.luau# Render mèo đi theo (Active Squad) & chạy trong Plot
    │   └── WorldFXController.luau  # Hiệu ứng Mưa/Tuyết/Blood Moon/Salmon Rain
    └── Main.client.luau
```

---

## 2. Data Schema (ProfileStore)

Lưu toàn bộ dữ liệu người chơi dưới dạng 1 bảng duy nhất. Mỗi con mèo có `uid` riêng (`HttpService:GenerateGUID(false)`) để phục vụ Trading và chống dupe.

```lua
export type CatData = {
    uid: string,
    breedId: string,        -- VD: "MaleCalico", "MaineCoon"
    weight: number,         -- kg (1.50 - 20.00)
    mutation: string?,      -- nil | "Drenched" | "Frosted" | "Gilded" | "Spectral"
    trait: string?,         -- nil | "Chonky" | "Lazy" | "Nimble" | "OddEyed" | "MidasPaw"
    locked: boolean,        -- Khóa tránh Auto-Release / bán nhầm
    caughtAt: number,       -- os.time()
}

export type PlayerData = {
    schemaVersion: number,
    currencies: {
        pawCoins: number,
        goldenCatnip: number,
    },
    inventory: {
        bait: { [string]: number },      -- { BasicFish = 12, WagyuPate = 2 }
        scrap: { [string]: number },     -- { Cardboard = 20, Wood = 15 }
    },
    cats: { [string]: CatData },         -- Map theo uid để truy xuất O(1)
    activeSquad: { string },             -- Danh sách uid mèo đi theo (giới hạn theo Sanctuary Lv.1–5 lần lượt là 3/3/4/5/6)
    sanctuaryCrew: { string },           -- Danh sách uid mèo ở nhà (giới hạn theo Sanctuary Lv.1–5 lần lượt là 4/7/10/14/18)
    sanctuary: {
        tier: number,                    -- 1..5
        furniture: { string },           -- Danh sách ID đồ trang trí đã sở hữu
        foodLevel: number,               -- 0..100 (Soft Upkeep, 100 tương đương 4 giờ)
        lureBowls: {                     -- Trạng thái các bát dụ đang chạy
            [number]: { baitId: string, readyAt: number }?
        },
    },
    unlockedZones: { [string]: boolean },
    catIndex: {
        breeds: { [string]: boolean },
        mutations: { [string]: boolean },
        colossal: { [string]: boolean },
        claimedMilestones: { [number]: boolean },
    },
    pity: {
        tamingFails: number,             -- Tăng nhẹ độ rộng Petting Zone khi thua liên tiếp
    },
    settings: {
        autoReleaseMaxRarity: string?,   -- VD: "Common"
        autoReleaseMaxWeight: number?,
    },
    meta: {
        lastLogoutTime: number,          -- Dùng tính Offline Progression
        heaviestCatKg: number,           -- Phục vụ OrderedDataStore
        dailyCatnipDrops: {              -- Trần tối đa 3 Golden Catnip/ngày từ Midas Paw
            dayIndex: number,
            count: number,
        },
        processedReceipts: { [string]: boolean }, -- Chống cộng trùng Dev Product
    },
}
```

---

## 3. Luồng Client – Server & Đồng bộ Trạng thái

* **Trạng thái toàn World (WorldState):** Lưu bằng **Attributes** trên một Folder `ReplicatedStorage.WorldState` (VD: `TimeOfDay`, `Weather`, `ActiveEvent`, `ServerLuckMultiplier`, `BoostExpiresAt`). Đặt trong `ReplicatedStorage` tối ưu runtime hơn `Workspace` vì luôn đồng bộ sẵn tới Client mà không chịu ảnh hưởng của StreamingEnabled hay cây render/physics. Client chỉ cần lắng nghe `GetAttributeChangedSignal` để đổi ánh sáng, hạt mưa và banner UI — không cần spam RemoteEvent.
* **Trạng thái riêng Người chơi:** Server gửi bản sao `PlayerData` khi vào game và gửi diff nhỏ mỗi khi có thay đổi (tiền, kho đồ, mèo mới) qua RemoteEvent `DataUpdated`.
* **Render Mèo (Tối ưu hiệu năng):**
  * Server **không** dùng `Humanoid` cho 200 con mèo trong server (sẽ tụt FPS/tăng ping nặng).
  * Server chỉ giữ logic dữ liệu và vị trí đại diện nhẹ; **Client tự render model mèo + animation** chạy quanh Sanctuary và bám theo chủ bằng `RunService.Heartbeat` + nội suy (CFrame lerp).

---

## 4. Chống Exploit & Server-Authoritative

Nguyên tắc: **Không bao giờ tin dữ liệu từ Client.**

| Hệ thống | Nguy cơ Exploit | Cách chặn trên Server |
| :--- | :--- | :--- |
| **Gacha / Lure** | Client tự gửi kết quả roll mèo Secret | Server tự tính `WeightedRNG`, Client chỉ gửi lệnh `RequestCollectBowl(bowlIndex)` sau khi `os.time() >= readyAt`. |
| **Wild Spawn** | Script teleport cướp mèo hoặc bắt vô hạn | Dùng **Per-Player Claim** (`claimedUserIds[player.UserId] = true`) + kiểm tra khoảng cách (`(playerPos - spawnPos).Magnitude <= 25`) trước khi mở minigame. |
| **Taming Minigame** | Script gửi thẳng tín hiệu "Thắng" ngay lập tức | Server lưu `sessionStartTime` + độ khó của con mèo đang roll. Nếu Client báo thắng nhanh hơn thời gian tối thiểu vật lý (VD: `< 2.5s`) -> từ chối và đánh dấu nghi vấn. |
| **Trading Plaza** | Dupe mèo bằng cách ngắt mạng lúc trade | Bắt buộc dùng **ProfileStore Session Locking**. Thực hiện **Atomic Swap** trên cùng 1 frame trong bộ nhớ trước khi save; nếu 1 trong 2 người rời game giữa chừng -> hủy toàn bộ giao dịch. |
| **Monetization** | Mua Dev Product nhưng bị crash trước khi nhận | Lưu `receiptInfo.PurchaseId` vào `meta.processedReceipts` trong ProfileStore, chỉ trả về `Enum.ProductPurchaseDecision.PurchaseGranted` sau khi lưu thành công. |

---

## 5. Lộ trình Xây dựng MVP (Phased Roadmap)

Chia làm 4 giai đoạn để luôn có bản chạy thử (playable build) sớm nhất:

1. **Phase 1 — Core Loop (Chơi được 1 người):** DataService (ProfileStore) + Plot Sanctuary Lv.1 + Đặt mồi Lure Bowl + Roll RNG (Breed/Weight) + Thu nhập Paw Coins cơ bản.
2. **Phase 2 — Map & Active Gameplay:** Xây 2 Zone đầu (*The Alley*, *City Park*) + Scavenging + Fishing + Wild Spawn với Taming Minigame + Active Squad đi theo.
3. **Phase 3 — Retention & Monetization:** Đủ 5 Zone + Mutation/Weather/Day-Night + Server Events + Offline Progression + Cat Index + Gamepasses & Server Boost (*Salmon Rain*).
4. **Phase 4 — Endgame & Social:** Sub-place **Trading Plaza** + Trade 2 bước có thuế 5% + Leaderboards + tối ưu hóa UI Mobile/Localization (EN gốc).
