import json
import unittest

from tools import check_flat_props as flat


class FlatPropsTest(unittest.TestCase):
    def test_no_view_gains_a_flat_prop(self):
        counts, problems = flat.run()
        known = json.loads(flat.BASELINE.read_text(encoding="utf-8"))
        self.assertGreater(len(counts), 100)
        self.assertEqual([], problems + flat.check(counts, known))

    def test_a_new_flat_ladder_is_caught(self):
        ladder = "func _draw_ladder(x: float) -> void:\n\tfor rung in 9: draw_rect(Rect2(x, rung * 19, 24, 4), Color.RED)\n"
        found, wrong = flat.audit(ladder)
        self.assertEqual([2], [number for number, _line in found])
        self.assertEqual([], wrong)
        self.assertEqual(1, len(flat.check({"new_view.gd": 1}, {})))

    def test_wrapping_the_shape_in_a_helper_does_not_hide_it(self):
        source = "func _block(r: Rect2, tone: Color) -> void:\n\tdraw_rect(r, tone)\n\nfunc _draw_scene() -> void:\n\t_block(A, RED)\n\t_block(B, RED)\n"
        self.assertEqual(3, len(flat.audit(source)[0]))

    def test_meters_and_shadows_are_allowed_when_they_say_so(self):
        source = "## Flat: meter\nfunc _draw_gauge() -> void:\n\tdraw_rect(A, RED)\n\nfunc _draw_scene() -> void:\n\tdraw_circle(A, 3, RED)\n"
        self.assertEqual([6], [number for number, _line in flat.audit(source)[0]])
        self.assertTrue(flat.audit("## Flat: because\nfunc a() -> void:\n\tpass\n")[1])

    def test_one_line_may_carry_its_own_reason(self):
        source = "func _draw_scene() -> void:\n\tdraw_rect(A, RED) # flat: particle\n\tdraw_rect(B, RED)\n\tdraw_rect(C, RED) # flat: nice\n"
        found, wrong = flat.audit(source)
        self.assertEqual([3], [number for number, _line in found])
        self.assertEqual(1, len(wrong))

    def test_a_count_may_only_fall(self):
        self.assertEqual([], flat.check({"a": 3}, {"a": 3}))
        self.assertIn("allowed", flat.check({"a": 4}, {"a": 3})[0])
        self.assertIn("--write", flat.check({"a": 2}, {"a": 3})[0])


if __name__ == "__main__":
    unittest.main()
