# Development Provenance

`dev/rosenyin` starts from frozen baseline `ace69f4`, tagged
`baseline-bk-20261015` on `baseline/bk`. The application and README are now
restored byte for byte from original master `d843031`; tests and provenance
files are the development-specific exceptions. `BASELINE.md` remains the
unchanged historical snapshot record. Baseline and master refs remain intact.

The grouped history integration restores standalone `launch_control_msgs`
interface names, source cleanup, diagnostics (`4cf7077`), process management
and launch-failure handling (`1ed8a4f`, `4a07f9a`), and startup environment
handling (`d843031`). The fifth configuration field, `check_status`, already
exists in the backup; it is not newly introduced. The sixth field,
`force_kill`, is new relative to that backup.

Original service-generation change `eb8a659` will be cherry-picked separately
later; it is not part of this restoration.

Compare committed development and the preserved comparison branch:

```bash
git diff baseline-bk-20261015..dev/rosenyin
git diff baseline-bk-20261015..0_1_0a1
```

Before committing, `git diff baseline-bk-20261015` shows the tracked working
tree restoration; the ref-to-ref comparisons do not include uncommitted work.

Regression tests retain baseline byte equality when version
`ros2-20260326-1` and the local backup are present. Master assertions cover
interface and diagnostic differences, the sixth field, and missing-executable
failure. Both versions retain the five-field parser and owned temporary sleep
launch/stop checks. Tests do not instantiate a ROS node or access hardware.

Run against the verified isolated master build:

```bash
source /opt/ros/humble/setup.bash
source /tmp/launch-control-dev-20261015/install/setup.bash
cd /home/agilex/develop/launch_control/launch_control_ws2/src/launch-control-ros2
/usr/bin/python3 -m unittest discover -s tests -v
```
