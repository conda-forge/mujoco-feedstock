"""Functional test for the MuJoCo OpenUSD decoder plugin."""

import os
import tempfile

import mujoco
from mujoco.usd import MjcPhysics, exporter, layer_sink, writer
from pxr import Plug, Usd

MINIMAL_USDA = """#usda 1.0
(
    defaultPrim = "World"
    metersPerUnit = 1
    upAxis = "Z"
)

def Xform "World"
{
    def PhysicsScene "PhysicsScene" (
        prepend apiSchemas = ["MjcSceneAPI"]
    )
    {
        double mjc:option:timestep = 0.002
    }

    def Sphere "Ball" (
        prepend apiSchemas = ["PhysicsRigidBodyAPI", "PhysicsCollisionAPI"]
    )
    {
        double radius = 0.1
        double3 xformOp:translate = (0, 0, 1)
        uniform token[] xformOpOrder = ["xformOp:translate"]
    }
}
"""


def main() -> None:
    mjc_plugin = Plug.Registry().GetPluginWithName("mjcPhysics")
    assert mjc_plugin is not None, "mjcPhysics plugin not auto-registered with OpenUSD"

    with tempfile.TemporaryDirectory() as tmp:
        usda_path = os.path.join(tmp, "scene.usda")
        with open(usda_path, "w", encoding="utf-8") as f:
            f.write(MINIMAL_USDA)

        spec = mujoco.MjSpec.from_file(usda_path)
        model = spec.compile()
        assert model.nbody >= 2, f"Expected >=2 bodies (world + Ball), got {model.nbody}"
        assert model.ngeom >= 1, f"Expected >=1 geom (Ball), got {model.ngeom}"

        data = mujoco.MjData(model)
        mujoco.mj_step(model, data)

        stage = Usd.Stage.CreateInMemory()
        sink = layer_sink.LayerSink(stage)
        usd_writer = writer.UsdWriter(stage, spec, model)
        usd_writer.add_sink(sink.update)
        usd_writer.update(data)

        assert hasattr(MjcPhysics, "SceneAPI")
        assert hasattr(exporter, "USDExporter")

    print(
        f"USD functional test passed: nbody={model.nbody}, ngeom={model.ngeom}"
    )


if __name__ == "__main__":
    main()
