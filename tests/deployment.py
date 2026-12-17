"""Exercise the upload protocol without credentials or external writes."""
import unittest
from unittest.mock import patch

from tools import publish_place as release


class PublishTest(unittest.TestCase):
    def test_poll_and_confirm_revision(self):
        result = {"path": "assets/123", "isPublished": True, "revisionId": "42"}
        with patch.object(release, "request", side_effect=[
            {"path": "operations/abc-123"}, {"done": False}, {"done": True, "response": result}
        ]) as request, patch.object(release.time, "sleep"):
            self.assertEqual(release.publish(123, b"<roblox />"), "42")
            upload, poll, retry = request.call_args_list
            self.assertEqual(upload.args[:2], ("PATCH", "assets/123"))
            self.assertIn(b'"published": true', upload.args[2])
            self.assertIn(b"application/xml\r\n\r\n<roblox />", upload.args[2])
            self.assertEqual(poll.args, ("GET", "operations/abc-123"))
            self.assertEqual(poll, retry)

    def test_reject_unconfirmed_publish(self):
        for bad in ({"error": {"code": 7}}, {"done": True, "response": {"path":"assets/999","isPublished":True}},
                    {"done": True, "response": {"path":"assets/123","isPublished":False}}):
            with patch.object(release, "request", return_value={"path":"operations/xyz", **bad}), self.assertRaises(SystemExit):
                release.publish(123, b"<roblox />")
