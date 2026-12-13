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

    def test_reputation(self):
        rep = {r["name"]: r for r in self.db["reputation"]}
        self.assertEqual(rep["Darnassus"]["standing"], "Honored")
        self.assertEqual(rep["Darnassus"]["current"], 3500)
        self.assertEqual(rep["Darnassus"]["max"], 12000)
        self.assertEqual(rep["Timbermaw Hold"]["standingID"], 3)
        self.assertEqual(rep["Timbermaw Hold"]["value"], -1200)
        self.assertEqual(self.db["collapsedHeaders"], ["Inactive"])

    def test_bag_items(self):
        items = self.db["bagItems"]
        self.assertIsInstance(items, list)
        self.assertEqual(items[0], {"id": 21377, "name": "Deadwood Headdress Feather", "count": 7})
        self.assertEqual(items[1]["startsQuest"], 8470)
        self.assertIs(items[1]["questActive"], False)
        self.assertNotIn("startsQuest", items[0])

    def test_talents(self):
        t = self.db["talents"]
        self.assertEqual([tab["name"] for tab in t["tabs"]], ["Arcane", "Fire", "Frost"])
        self.assertEqual(sum(tab["points"] for tab in t["tabs"]), 41)
        self.assertEqual(t["unspent"], 0)

    def test_empty_table_is_list(self):
        self.assertEqual(self.db["emptyList"], [])

    def test_json_roundtrip(self):
        json.dumps(self.db)


if __name__ == "__main__":
    unittest.main()
