import importlib.util, json, pathlib, unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
SPEC = importlib.util.spec_from_file_location(
    "parse_snapshot",
    ROOT / "plugins/wow-forever-companion/skills/wow-quest-helper/references/parse_snapshot.py")
mod = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(mod)

SAMPLE = (ROOT / "tests/fixtures/ClaudeContext.lua").read_text(encoding="utf-8")


class ParseSnapshot(unittest.TestCase):
    def setUp(self):
        self.db = mod.parse(SAMPLE)["ClaudeContextDB"]

    def test_scalars(self):
        self.assertEqual(self.db["name"], "Thäldrin")
        self.assertEqual(self.db["level"], 50)
        self.assertEqual(self.db["class"], "MAGE")

    def test_quest_log(self):
        q = self.db["quests"][0]
        self.assertEqual(q["title"], "Release Them")
        self.assertEqual(q["id"], 3372)
        self.assertFalse(q["objectives"][0]["done"])
        self.assertEqual(q["objectives"][0]["text"], 'Mysterious Artifact: 0/1')

    def test_completed_ids_are_a_list(self):
        self.assertEqual(self.db["completedQuestIDs"], [3371, 3441, 4024])

    def test_escapes(self):
        self.assertEqual(self.db["subzone"], 'The "Slag" Pit\nLower')

    def test_position_floats(self):
        self.assertAlmostEqual(self.db["position"]["x"], 38.9)

    def test_json_roundtrip(self):
        json.dumps(self.db)


if __name__ == "__main__":
    unittest.main()
