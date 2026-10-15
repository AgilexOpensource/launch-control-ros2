import ast
import importlib.util
from pathlib import Path
import tempfile
from types import SimpleNamespace
import unittest


REPO_ROOT = Path(__file__).resolve().parents[1]
SOURCE_PATH = REPO_ROOT / "launch_control/scripts/launch_control.py"
BACKUP_PATH = REPO_ROOT / "launch_control/bk/launch_control.py"


class BaselineTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        spec = importlib.util.spec_from_file_location("bk_baseline_under_test", SOURCE_PATH)
        if spec is None or spec.loader is None:
            raise RuntimeError("Cannot load baseline module")
        cls.module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(cls.module)

    def test_source_parses_and_compiles(self):
        source = SOURCE_PATH.read_bytes()
        tree = ast.parse(source, filename=str(SOURCE_PATH))
        compile(tree, str(SOURCE_PATH), "exec")
        self.assertEqual(source.splitlines()[0], b"#! /usr/bin/env python3.10")
        self.assertEqual(self.module.VERSION, "ros2-20260326-1")
        imports = [
            node.module
            for node in ast.walk(tree)
            if isinstance(node, ast.ImportFrom) and node.module
        ]
        self.assertIn("data_msgs.msg", imports)
        self.assertIn("data_msgs.srv", imports)
        self.assertFalse(any(name.startswith("launch_control_msgs") for name in imports))
        self.assertNotIn(b"force_kill", source)
        self.assertNotIn(b"diagnostic", source)

    def test_source_matches_local_backup(self):
        if not BACKUP_PATH.is_file():
            self.skipTest("Local untracked backup is not distributed")
        self.assertEqual(SOURCE_PATH.read_bytes(), BACKUP_PATH.read_bytes())

    def test_five_field_config_and_defaults(self):
        with tempfile.TemporaryDirectory(prefix="bk-config-", dir="/tmp") as home:
            config_path = Path(home) / self.module.EXTEND_LAUNCH_CONFIG_NAME
            config_path.write_text(
                '"defaults", `/usr/bin/sleep 60`\n'
                '"unchecked", `/usr/bin/sleep 60`, true, true, false\n'
                '"quiet", `/usr/bin/sleep 60`, false, true, true\n',
                encoding="utf-8",
            )
            holder = SimpleNamespace(
                home=home,
                extend_launch_config_info=self.module.ConfigInfo(),
                extend_launch_dict={},
                add_extend_id=lambda launch_id: True,
            )
            self.module.LaunchControlRosNode.load_extend_launch_config(holder)
            self.assertEqual(set(holder.extend_launch_dict), {"defaults", "unchecked", "quiet"})
            defaults = holder.extend_launch_dict["defaults"]
            self.assertEqual(defaults.get_cmd_raw(), ["/usr/bin/sleep", "60"])
            self.assertTrue(defaults.get_enable_output())
            self.assertFalse(defaults.get_multi_log_mode())
            self.assertTrue(defaults.get_check_status())
            unchecked = holder.extend_launch_dict["unchecked"]
            self.assertTrue(unchecked.get_enable_output())
            self.assertTrue(unchecked.get_multi_log_mode())
            self.assertFalse(unchecked.get_check_status())
            quiet = holder.extend_launch_dict["quiet"]
            self.assertFalse(quiet.get_enable_output())
            self.assertFalse(quiet.get_multi_log_mode())
            self.assertTrue(quiet.get_check_status())
            self.assertTrue(all(not process.exist for process in holder.extend_launch_dict.values()))
            self.assertEqual(
                holder.extend_launch_config_info.last_config_time, config_path.stat().st_mtime
            )

    def test_publish_status_without_node(self):
        messages = []
        holder = SimpleNamespace(
            extend_launch_dict={
                "stopped": SimpleNamespace(is_run=lambda: False, get_check_status=lambda: True),
                "unchecked": SimpleNamespace(is_run=lambda: False, get_check_status=lambda: False),
                "running": SimpleNamespace(is_run=lambda: True, get_check_status=lambda: True),
            },
            launch_status_pub=SimpleNamespace(publish=messages.append),
        )
        self.module.LaunchControlRosNode.publish_status(holder)
        self.assertEqual(len(messages), 1)
        self.assertEqual(list(messages[0].launch_id_list), ["stopped", "unchecked", "running"])
        self.assertEqual(list(messages[0].launch_status), [False, True, True])

    def test_own_sleep_launch_and_shutdown(self):
        process = self.module.LaunchProcess(
            cmd_raw=["/usr/bin/sleep", "60"], enable_output=False
        )
        child = None
        try:
            self.assertTrue(process.launch())
            child = process.child
            self.assertIsNone(child.poll())
            self.assertTrue(process.is_run())
            self.assertFalse(process.launch())
            self.assertTrue(process.shutdown())
            self.assertIsNotNone(child.poll())
            self.assertFalse(process.is_run())
            self.assertFalse(process.run)
            self.assertFalse(process.load)
        finally:
            if child is None:
                child = getattr(process, "child", None)
            if child is not None and child.poll() is None:
                child.kill()
                child.wait(timeout=5)
            process.reset()


if __name__ == "__main__":
    unittest.main()
