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
│   │   ├── TradeService.luau       # Đối soát giao dịch + khóa 3s + Trading Tax (Trading Plaza)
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
        bait: { [string]: number },      -- { DriedSardine = 12, WagyuPate = 2 }
        scrap: number,
        shopWindow: number,
        purchased: { [string]: number },
    },
    cats: { [string]: CatData },         -- Map theo uid để truy xuất O(1)
    activeSquad: { string },             -- Danh sách uid mèo đi theo (giới hạn theo Sanctuary Lv.1–5 lần lượt là 3/3/4/5/6)
    sanctuaryCrew: { string },           -- Danh sách uid mèo ở nhà (giới hạn theo Sanctuary Lv.1–5 lần lượt là 4/7/10/14/18)
    sanctuary: {
        tier: number,                    -- 1..5
        furniture: { string },           -- Danh sách ID đồ trang trí đã sở hữu
        foodLevel: number,               -- 0..100 (Soft Upkeep, 100 tương đương 4 giờ)
        lureBowls: {                     -- Trạng thái các bát dụ đang chạy
            [number]: { baitId: string, readyAt: number, result: CatData }?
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
        settledAt: number,
        coinRemainder: number,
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
* **Trạng thái riêng Người chơi:** Server gửi dữ liệu hiển thị (loại meta và kết quả bát chưa nhận) khi vào game và gửi diff nhỏ mỗi khi có thay đổi (tiền, kho đồ, mèo mới) qua RemoteEvent `DataUpdated`.
* **Render Mèo (Tối ưu hiệu năng):**
  * Server **không** dùng `Humanoid` cho 200 con mèo trong server (sẽ tụt FPS/tăng ping nặng).
  * Server chỉ giữ logic dữ liệu và vị trí đại diện nhẹ; **Client tự render model mèo + animation** chạy quanh Sanctuary và bám theo chủ bằng `RunService.Heartbeat` + nội suy (CFrame lerp).

---

## 4. Chống Exploit & Server-Authoritative

Nguyên tắc: **Không bao giờ tin dữ liệu từ Client.**

| Hệ thống | Nguy cơ Exploit | Cách chặn trên Server |
| :--- | :--- | :--- |
| **Gacha / Lure** | Client tự gửi kết quả roll mèo Secret | Server kiểm tra chủ bát, slot mở, bát trống, kho và mồi. Trừ mồi và lưu kết quả cùng hạn nhận trong một lần cập nhật profile. Khi nhận, kiểm tra lại chủ, hạn và kho. Kho đầy giữ nguyên bát. Thêm uid, ghi Index và xóa kết quả cùng lúc, không yield. Yêu cầu lặp không cấp thêm mèo. |
| **Wild Spawn** | Script teleport cướp mèo hoặc bắt vô hạn | Dùng **Per-Player Claim** (`claimedUserIds[player.UserId] = true`) + kiểm tra khoảng cách (`(playerPos - spawnPos).Magnitude <= 25`) trước khi mở minigame. |
| **Taming Minigame** | Kết quả thiếu căn cứ | Server giữ phiên, mô phỏng Bond từ thao tác giữ/nhả theo đồng hồ server, tự kết thúc và cấp thưởng một lần. |
| **Trading Plaza** | Chỉ lưu được một bên | Khóa tài sản hai bên, lưu ý định theo mã giao dịch trước khi chuyển. Lưu quyết định hoàn tất hoặc hủy bền vững. Mỗi profile áp dụng quyết định một lần theo mã, đối soát giao dịch dở khi tải trước khi mở khóa. |
| **Monetization** | Mua lặp | Lưu PurchaseId cùng phần thưởng, chỉ xác nhận sau khi lưu thành công. |

[ProfileStore](https://github.com/MadStudioRoblox/ProfileStore) khóa phiên từng profile. [DataStore](https://create.roblox.com/docs/cloud-services/data-stores/player-data-purchasing) cập nhật nguyên tử từng key. Trước khi mở trade phải thử phục hồi sau từng lần ghi và kiểm tra bảo toàn tài sản sau thuế.

## 5. Phạm vi triển khai

Theo [roadmap](../plan/01-master-roadmap.md). Schema trên là đích thiết kế. Chỉ thêm trường theo tính năng đã bật, tăng schemaVersion và kiểm tra chuyển đổi với bản lưu cũ. Nếu tải lỗi, không ghi đè bằng profile mới.
