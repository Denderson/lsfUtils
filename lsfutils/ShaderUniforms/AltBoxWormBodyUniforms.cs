using UnityEngine;
using static lsfUtils.Plugin;

namespace lsfUtils.ShaderUniforms;

public class AltBoxWormBodyUniforms
{
    public static Color altBoxWormColor = new(0.5f, 0.5f, 0.5f);
    public void SetColors(Color color)
    {
        altBoxWormColor = color;
    }

    public void PushGlobals()
    {
        Shader.SetGlobalColor("_fireBoxWormBody", altBoxWormColor);
    }
}
public class SnowBoxWormBodyUniforms
{
    public static Color snowBoxWormColor = new(0.5f, 0.5f, 0.5f);
    public void SetColors(Color color)
    {
        snowBoxWormColor = color;
    }

    public void PushGlobals()
    {
        Shader.SetGlobalColor("_snowBoxWormBody", snowBoxWormColor);
    }
}
public class ElectricBoxWormBodyUniforms
{
    public static Color electricBoxWormColor = new(0.5f, 0.5f, 0.5f);
    public void SetColors(Color color)
    {
        electricBoxWormColor = color;
    }

    public void PushGlobals()
    {
        Shader.SetGlobalColor("_electricBoxWormBody", electricBoxWormColor);
    }
}
public class InactiveBoxWormBodyUniforms
{
    public static Color inactiveBoxWormColor = new(0.5f, 0.5f, 0.5f);
    public void SetColors(Color color)
    {
        inactiveBoxWormColor = color;
    }

    public void PushGlobals()
    {
        Shader.SetGlobalColor("_inactiveBoxWormBody", inactiveBoxWormColor);
    }
}