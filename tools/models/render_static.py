"""Front / back / side previews of static reduced models: env NAMES=radiant_inquisitor_tripo,... -> docs/models/<name>_front/back/side.png."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import render_tripo_lineup as rt  # noqa: E402

for n in os.environ["NAMES"].split(","):
    rt.single(n)
