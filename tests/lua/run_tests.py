"""Runs ClaudeContext.lua's route code under Lua 5.1 (lupa) with stubbed WoW APIs.

Run: pip install lupa && python3 tests/lua/run_tests.py
Quest IDs and names here are made up; they only drive the simulation.
"""
import pathlib
import re
import sys
import unittest

try:
    from lupa.lua51 import LuaRuntime
except ImportError:  # pragma: no cover
    sys.exit("lupa is required: pip install lupa")

ROOT = pathlib.Path(__file__).resolve().parents[2]
ADDON = ROOT / "plugins/wow-forever-companion/addon/ClaudeContext"
STUBS = pathlib.Path(__file__).resolve().parent / "wow_stubs.lua"

CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:0|t"
DIM = "|cff808080"

QUESTS = """
SIM.quests[9001] = { title = "Amber Run", objectives = { { name = "Blood Amber", have = 0, need = 15 } } }
SIM.quests[9002] = { title = "Cull the Pack", objectives = { { name = "Ravager slain", have = 0, need = 8 },
                                                            { name = "Ravager Pelt", have = 0, need = 4 } } }
SIM.quests[9003] = { title = "Bark Samples", objectives = { { name = "Corrupted Bark", have = 0, need = 6 } } }
SIM.quests[9004] = { title = "Report Back", objectives = {} }
SIM.quests[9005] = { title = "Yeti Hides", objectives = { { name = "Yeti Hide", have = 0, need = 10 } } }
"""

AREA_ROUTE = """
ClaudeContextRoute = {
  id = "test-area", title = "Area test", goal = "Test",
  steps = {
    { zone = "Felwood", mapID = 1448, x = 50, y = 30, label = "North Felwood loop",
      note = "Clear the camp, then the grove.",
      tasks = {
        { questID = 9001, action = "complete", label = "Amber Run" },
        { questID = 9002, action = "complete", label = "Cull the Pack" },
        { questID = 9003, action = "complete", label = "Bark Samples" },
      } },
    { zone = "Felwood", mapID = 1448, x = 51, y = 82, label = "Camp: hand in",
      tasks = {
        { questID = 9001, action = "turnin", label = "Turn in Amber Run" },
        { questID = 9004, action = "pickup", label = "Pick up Report Back" },
      } },
  },
}
"""

LEGACY_ROUTE = """
ClaudeContextRoute = {
  id = "test-legacy", title = "Legacy test",
  steps = {
    { zone = "Felwood", mapID = 1448, x = 50, y = 30, questID = 9001, action = "turnin",
      label = "Camp: turn in Amber Run", note = "By the fire." },
    { kind = "fly", label = "Everlook", note = "Flight master", arrive = { zone = "Winterspring", subzone = "Everlook" } },
    { zone = "Winterspring", questID = 9005, action = "pickup", label = "Everlook: pick up Yeti Hides" },
  },
}
"""

TRAVEL_TASK_ROUTE = """
ClaudeContextRoute = {
  id = "test-travel-tasks", title = "Travel with tasks",
  steps = {
    { kind = "walk", label = "Everlook", arrive = { zone = "Winterspring", subzone = "Everlook" },
      note = "Kill yetis on the way.",
      tasks = { { questID = 9005, action = "complete", label = "Yeti Hides" } } },
    { zone = "Winterspring", mapID = 1452, x = 61, y = 38, label = "Everlook: hand in",
      tasks = { { questID = 9005, action = "turnin", label = "Turn in Yeti Hides" },
                { questID = 9004, action = "turnin", label = "Turn in Report Back" } } },
  },
}
"""


class Game:
    def __init__(self, route_lua, api="classic", settings=None, setup=""):
        self.lua = LuaRuntime(unpack_returned_tuples=True)
        self.g = self.lua.globals()
        self._run(STUBS.read_text(), "@wow_stubs.lua")
        self.sim = self.g.SIM
        self.sim.useApi(api)
        self._run(QUESTS + setup, "=setup")
        self._run((ADDON / "ClaudeRoute.lua").read_text(), "@ClaudeRoute.lua")
        assert self.g.ClaudeContextRoute is None, "ClaudeRoute.lua must ship empty"
        self._run(route_lua, "=route")
        self._run((ADDON / "ClaudeContext.lua").read_text(), "@ClaudeContext.lua", "ClaudeContext")
        # The client loads SavedVariables after the addon's files, before ADDON_LOADED.
        if settings:
            self._run("ClaudeContextSettings = " + settings, "=savedvariables")
        self.sim.fire("ADDON_LOADED", "ClaudeContext")
        self.sim.runTimers()
        self.seen = 0

    def _run(self, src, name, *args):
        res = self.g.loadstring(src, name)
        fn, err = res if isinstance(res, tuple) else (res, None)
        if fn is None:
            raise SyntaxError(err)
        return fn(*args)

    def lua_exec(self, src):
        return self._run(src, "=test")

    def event(self, name="QUEST_LOG_UPDATE"):
        self.sim.fire(name)
        self.sim.runTimers()

    def chat(self):
        """Chat lines printed since the last call, colour codes stripped."""
        lines = [plain(self.sim.printed[i]) for i in range(self.seen + 1, len(self.sim.printed) + 1)]
        self.seen = len(self.sim.printed)
        return lines

    def tracker_raw(self):
        t = self.g.ClaudeContextTracker
        if not t.shown:
            return None
        title, tasks, note = (t.children[i] for i in (1, 2, 3))
        lines = [title.text]
        if tasks.shown and tasks.text:
            lines += tasks.text.split("\n")
        if note.text:
            lines.append(note.text)
        return lines

    def tracker(self):
        raw = self.tracker_raw()
        return None if raw is None else [plain(l) for l in raw]

    def tracker_height(self):
        return self.g.ClaudeContextTracker.height

    def settings(self):
        return self.sim.serialize(self.g.ClaudeContextSettings)


def plain(s):
    s = s.replace(CHECK, "[x]")
    return re.sub(r"\|c[0-9a-fA-F]{8}|\|r", "", s)


def dump(game, heading):
    print(f"\n--- {heading} ---")
    for line in game.tracker() or ["(tracker hidden)"]:
        print("  " + line)


class AreaSteps(unittest.TestCase):
    def setUp(self):
        self.game = Game(AREA_ROUTE, setup="SIM.pickup(9001); SIM.pickup(9002); SIM.pickup(9003)")
        self.game.chat()

    def test_tracker_shows_each_task_with_progress(self):
        g = self.game
        g.lua_exec("SIM.progress(9001, 1, 7); SIM.progress(9002, 1, 3)")
        g.event()
        self.assertEqual(g.tracker(), [
            "1/2  North Felwood loop",
            "- Amber Run: Blood Amber 7/15",
            "- Cull the Pack: Ravager slain 3/8, Ravager Pelt 0/4",
            "- Bark Samples: Corrupted Bark 0/6",
            "Clear the camp, then the grove.",
        ])
        # title 12 + three task lines 36 + note 12, plus padding 10 + 3 + 4
        self.assertEqual(g.tracker_height(), 10 + 12 + 3 + 36 + 4 + 12)
        dump(g, "area step in progress (Classic quest log)")

    def test_finished_task_is_dimmed_and_announced_once(self):
        g = self.game
        g.lua_exec("SIM.progress(9001, 1, 15)")
        g.event()
        self.assertEqual(g.chat(), ["Claude Context: done: Amber Run"])
        raw = g.tracker_raw()
        self.assertTrue(raw[1].startswith(DIM + CHECK), raw[1])
        self.assertEqual(g.tracker()[1], "[x] Amber Run")
        for _ in range(3):
            g.event()
        self.assertEqual(g.chat(), [])
        self.assertEqual(g.tracker()[0], "1/2  North Felwood loop")

    def test_step_finishes_when_all_tasks_do(self):
        g = self.game
        g.lua_exec("SIM.progress(9001, 1, 15); SIM.progress(9003, 1, 6)")
        g.event()
        self.assertEqual(sorted(g.chat()), ["Claude Context: done: Amber Run", "Claude Context: done: Bark Samples"])
        g.lua_exec("SIM.progress(9002, 1, 8); SIM.progress(9002, 2, 4)")
        g.event()
        self.assertEqual(g.chat(), [
            "Claude Context: done: Cull the Pack",
            "Claude Context: done: North Felwood loop",
            "Claude Context: next (2/2): Camp: hand in",
        ])
        self.assertEqual(g.sim.arrow, "2. Camp: hand in")
        self.assertEqual(g.tracker(), [
            "2/2  Camp: hand in",
            "- Turn in Amber Run (ready to turn in)",
            "- Pick up Report Back",
        ])
        dump(g, "next area step: hand-ins")
        g.lua_exec("SIM.turnin(9001)")
        g.event("QUEST_TURNED_IN")
        self.assertEqual(g.chat(), ["Claude Context: done: Turn in Amber Run"])
        self.assertEqual(g.tracker()[1:], ["[x] Turn in Amber Run", "- Pick up Report Back"])
        dump(g, "one hand-in done")
        g.lua_exec("SIM.pickup(9004)")
        g.event("QUEST_ACCEPTED")
        self.assertEqual(g.chat(), [
            "Claude Context: done: Pick up Report Back",
            "Claude Context: done: Camp: hand in",
            "Claude Context: route finished. Save (minimap button) so Claude can plan the next one.",
        ])
        self.assertIsNone(g.tracker())

    def test_tasks_in_later_steps_tick_off_out_of_order(self):
        g = self.game
        g.lua_exec("SIM.pickup(9004)")
        g.event("QUEST_ACCEPTED")
        self.assertEqual(g.chat(), ["Claude Context: done: Pick up Report Back"])
        self.assertEqual(g.tracker()[0], "1/2  North Felwood loop")

    def test_task_state_persists_across_reload(self):
        g = self.game
        g.lua_exec("SIM.pickup(9004)")
        g.event("QUEST_ACCEPTED")
        saved = g.settings()
        self.assertIn('["test-area"]', saved)
        # After the reload the quest has been abandoned, but the task stays done
        # and is not announced again.
        g2 = Game(AREA_ROUTE, settings=saved, setup="SIM.pickup(9001); SIM.pickup(9002); SIM.pickup(9003)")
        self.assertNotIn("Claude Context: done: Pick up Report Back", g2.chat())
        self.assertEqual(g2.lua_exec(
            "return ClaudeContextSettings.routeTasks['test-area'][2][2]"), True)

    def test_skip_finishes_area_step(self):
        g = self.game
        g.lua_exec("SlashCmdList.CLAUDECONTEXT('skip')")
        g.sim.runTimers()
        self.assertEqual(g.tracker()[0], "2/2  Camp: hand in")

    def test_tooltip_lists_tasks(self):
        g = self.game
        g.lua_exec("SIM.progress(9001, 1, 4)")
        g.event()
        g.lua_exec("ClaudeContextMinimapButton.scripts.OnEnter(ClaudeContextMinimapButton)")
        tip = [plain(l) for l in g.sim.tooltip.values()]
        self.assertIn("Next (1/2): North Felwood loop", tip)
        self.assertIn("- Amber Run: Blood Amber 4/15", tip)


class ModernQuestApi(unittest.TestCase):
    def test_progress_from_c_questlog(self):
        g = Game(AREA_ROUTE, api="modern", setup="SIM.pickup(9001); SIM.pickup(9002)")
        g.lua_exec("SIM.progress(9001, 1, 7)")
        g.event()
        self.assertEqual(g.tracker()[1:4], [
            "- Amber Run: Blood Amber 7/15",
            "- Cull the Pack: Ravager slain 0/8, Ravager Pelt 0/4",
            "- Bark Samples (not in quest log)",
        ])
        dump(g, "area step (C_QuestLog fallback, one quest not picked up)")
        g.lua_exec("SIM.progress(9001, 1, 15)")
        g.event()
        self.assertIn("Claude Context: done: Amber Run", g.chat())


class TravelLegWithTasks(unittest.TestCase):
    def setUp(self):
        self.game = Game(TRAVEL_TASK_ROUTE, setup="SIM.zone = 'Winterspring'; SIM.pickup(9005); SIM.pickup(9004)")
        self.game.chat()

    def test_arrival_alone_does_not_finish_leg(self):
        g = self.game
        g.lua_exec("SIM.subzone = 'Everlook'; SIM.progress(9005, 1, 4)")
        g.event("ZONE_CHANGED")
        self.assertEqual(g.tracker(), ["1/2  Travel: Everlook", "- Yeti Hides: Yeti Hide 4/10", "Kill yetis on the way."])
        dump(g, "travel leg with a kill task")
        # Leaving Everlook again doesn't undo the arrival.
        g.lua_exec("SIM.subzone = ''; SIM.progress(9005, 1, 10)")
        g.event()
        self.assertEqual(g.chat(), [
            "Claude Context: done: Yeti Hides",
            "Claude Context: done: Everlook",
            "Claude Context: next (2/2): Everlook: hand in",
        ])

    def test_tasks_done_before_arrival_wait_for_arrival(self):
        g = self.game
        g.lua_exec("SIM.progress(9005, 1, 10)")
        g.event()
        self.assertEqual(g.chat(), ["Claude Context: done: Yeti Hides"])
        self.assertEqual(g.tracker()[:2], ["1/2  Travel: Everlook", "[x] Yeti Hides"])
        g.lua_exec("SIM.subzone = 'Everlook'")
        g.event("ZONE_CHANGED")
        self.assertEqual(g.chat()[0], "Claude Context: done: Everlook")

    def test_later_step_does_not_skip_open_tasks(self):
        g = self.game
        g.lua_exec("SIM.turnin(9004)")
        g.event("QUEST_TURNED_IN")
        self.assertEqual(g.chat(), ["Claude Context: done: Turn in Report Back"])
        self.assertEqual(g.tracker()[0], "1/2  Travel: Everlook")


class LegacySteps(unittest.TestCase):
    """Single-quest and travel steps behave as in 0.5.x."""

    def test_single_quest_and_travel_steps(self):
        g = Game(LEGACY_ROUTE, setup="SIM.pickup(9001)")
        g.chat()
        self.assertEqual(g.tracker(), ["1/3  Camp: turn in Amber Run", "By the fire."])
        self.assertEqual(g.tracker_height(), 14 + 12 + 12)
        self.assertEqual(g.sim.arrow, "1. Camp: turn in Amber Run")
        g.lua_exec("SIM.turnin(9001)")
        g.event("QUEST_TURNED_IN")
        self.assertEqual(g.chat(), ["Claude Context: done: Camp: turn in Amber Run",
                                    "Claude Context: next (2/3): Everlook"])
        self.assertEqual(g.tracker(), ["2/3  Fly: Everlook", "Flight master"])
        g.lua_exec("SIM.zone = 'Winterspring'; SIM.subzone = 'Everlook'")
        g.event("ZONE_CHANGED_NEW_AREA")
        self.assertEqual(g.chat(), ["Claude Context: done: Everlook",
                                    "Claude Context: next (3/3): Everlook: pick up Yeti Hides"])
        self.assertEqual(g.tracker(), ["3/3  Everlook: pick up Yeti Hides"])
        self.assertEqual(g.tracker_height(), 10 + 12)

    def test_later_step_ticks_earlier_travel(self):
        g = Game(LEGACY_ROUTE)
        g.chat()
        g.lua_exec("SIM.turnin(9001); SIM.pickup(9005)")
        g.event("QUEST_ACCEPTED")
        out = g.chat()
        self.assertIn("Claude Context: done: Everlook: pick up Yeti Hides", out)
        self.assertEqual(out[-1], "Claude Context: route finished. Save (minimap button) so Claude can plan the next one.")
        self.assertIsNone(g.tracker())


ARROW_ROUTE = """
ClaudeContextRoute = {
  id = "test-arrow", title = "Arrow test",
  steps = {
    { kind = "walk", label = "Moonglade", arrive = { zone = "Moonglade" } },
    { zone = "Felwood", mapID = 1448, x = 62.5, y = 24.2, questID = 9001, action = "turnin",
      label = "Talonbranch: turn in Amber Run" },
  },
}
"""


class ArrowFollowsCurrentStep(unittest.TestCase):
    """Found in play: a step without coordinates let the arrow point at a later step."""

    def test_no_arrow_while_current_step_has_no_coordinates(self):
        g = Game(ARROW_ROUTE, setup="SIM.pickup(9001)")
        self.assertIsNone(g.sim.arrow)
        g.lua_exec("SIM.zone = 'Moonglade'; SIM.subzone = ''")
        g.event("ZONE_CHANGED_NEW_AREA")
        self.assertEqual(g.sim.arrow, "2. Talonbranch: turn in Amber Run")


if __name__ == "__main__":
    unittest.main(verbosity=2)
