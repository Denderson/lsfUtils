using System;
using System.Runtime.InteropServices;
using UnityEngine;
using Watcher;
using static lsfUtils.Enums;
using static lsfUtils.Plugin;

namespace lsfUtils.Items.Spears.CopperSpears;

public static class CopperSpearHooks
{
    public static void ApplyHooks()
    {
        On.Watcher.LightningMaker.StaticBuildup.GetBestTarget += Watcher_LightningMaker_StaticBuildup_GetBestTarget;
        On.Watcher.LightningMaker.StrikeAOE.ctor += Watcher_LightningMaker_StrikeAOE_ctor;
        On.Watcher.LightningMaker.StrikeAOE.Update += Watcher_LightningMaker_StrikeAOE_Update;
        On.AbstractSpear.StuckInWallTick += AbstractSpear_StuckInWallTick;
        On.MoreSlugcats.SingularityBomb.Explode += MoreSlugcats_SingularityBomb_Explode;
        On.ElectricDeath.Update += ElectricDeath_Update;
        On.Watcher.ARZapper.ZapperContact += ARZapper_ZapperContact;
    }


    private static Vector2 Watcher_LightningMaker_StaticBuildup_GetBestTarget(On.Watcher.LightningMaker.StaticBuildup.orig_GetBestTarget orig, LightningMaker.StaticBuildup self)
    {
        Vector2 value = orig(self);

        bool targetSelected = false; //added this because having multiple copper spears in the room would make them cancel each other out, but now instead only the first one in the targets list ever gets chosen
        foreach (PhysicalObject Obj in self.targets)
        {
            if (Obj != null && !self.IsTargetForbidden(Obj) && !self.room.lightningMaker.IsPosProtected(Obj.firstChunk.pos) && Obj is CopperSpear cSpear)
            {
                if (Vector2.Distance(value, Obj.firstChunk.pos) <= 400 && !targetSelected)
                {
                    //"if a copper spear is close to the previously chosen striking pos, it's redirected onto the spear"
                    Log.LogMessage("copper spear selected for lightning!");
                    targetSelected = true;
                    return Obj.firstChunk.pos;
                }
            }
        }
        return value;
    }
    private static void Watcher_LightningMaker_StrikeAOE_ctor(On.Watcher.LightningMaker.StrikeAOE.orig_ctor orig, Watcher.LightningMaker.StrikeAOE self, Vector2 pos, float effectRadius, float killRadius, PhysicalObject[] targets, Room room, Color col)
    {
        foreach (PhysicalObject Obj in targets)
        {
            if (Obj is CopperSpear cSpear && Vector2.Distance(pos, cSpear.firstChunk.pos) < 100)
            {
                //"if close to a copper spear, lightning doesn't kill"
                orig(self, pos, effectRadius, 0f ,targets, room, col);
                return;
            }
        }
        orig(self, pos, effectRadius, killRadius, targets, room, col);
    }
    private static void Watcher_LightningMaker_StrikeAOE_Update(On.Watcher.LightningMaker.StrikeAOE.orig_Update orig, Watcher.LightningMaker.StrikeAOE self, bool eu)
    {
        orig(self, eu);
        for (int l = 0; l < self.targets.Length; l++)
        {
            CopperSpear cSpear = self.targets[l] as CopperSpear;
            if (cSpear != null && !cSpear.struck)
            {
                //charges copper spears based on their proximity to the strike pos. does nothing if too far away, unsure why
                cSpear.sources.Add("Lightning");
                cSpear.Charge(RWCustom.Custom.LerpMap(Vector2.Distance(self.pos, cSpear.firstChunk.pos), Math.Max(50, self.killRadius / 2), self.effectRadius / 2, 10f, 0.5f));
                Log.LogMessage($"Charged by lightning with intensity {RWCustom.Custom.LerpMap(Vector2.Distance(self.pos, cSpear.firstChunk.pos), Math.Max(50, self.killRadius / 2), self.effectRadius / 2, 10f, 0.5f)} (distance = {Vector2.Distance(self.pos, cSpear.firstChunk.pos)})");
                cSpear.struck = true;
            }
        }
    }

    private static void AbstractSpear_StuckInWallTick(On.AbstractSpear.orig_StuckInWallTick orig, AbstractSpear self, int ticks)
    {
        if (self is CopperSpearAbstract cSpearAbs)
        {
            //same thing for spears stuck in walls
            if (self.stuckInWallCycles > 0)
            {
                self.stuckInWallCycles = Math.Max(0, self.stuckInWallCycles - ticks);
                cSpearAbs.oxidization = Math.Min(cSpearAbs.oxidization++, 6);
                return;
            }
            if (self.stuckInWallCycles < 0)
            {
                self.stuckInWallCycles = Math.Min(0, self.stuckInWallCycles + ticks);
                cSpearAbs.oxidization = Math.Min(cSpearAbs.oxidization++, 6);
            }
        }
        else orig(self, ticks);
    }

    private static void MoreSlugcats_SingularityBomb_Explode(On.MoreSlugcats.SingularityBomb.orig_Explode orig, MoreSlugcats.SingularityBomb self)
    {
        orig(self);
        for (int m = 0; m < self.room.physicalObjects.Length; m++)
        {
            for (int n = 0; n < self.room.physicalObjects[m].Count; n++)
            {
                if (self.room.physicalObjects[m][n].abstractPhysicalObject.rippleLayer == self.abstractPhysicalObject.rippleLayer || self.room.physicalObjects[m][n].abstractPhysicalObject.rippleBothSides || self.abstractPhysicalObject.rippleBothSides)
                {
                    if (self.room.physicalObjects[m][n] is CopperSpear cSpear)
                    {
                        //charges copper spears based on their proximity to a singularity bomb explosion
                        cSpear.sources.Add("ZapCoil");
                        cSpear.Charge(RWCustom.Custom.LerpMap(RWCustom.Custom.Dist(self.room.physicalObjects[m][n].firstChunk.pos, self.firstChunk.pos), 350f, 1200f, 15f, 1f));
                        Log.LogMessage("charged by singularity bomb");
                    }
                }
            }
        }
    }

    private static void ElectricDeath_Update(On.ElectricDeath.orig_Update orig, ElectricDeath self, bool eu)
    {
        orig(self, eu);
        if (self.Intensity > 0.5f && UnityEngine.Random.value < RWCustom.Custom.LerpMap(self.Intensity, 0.5f, 1f, 0f, 0.5f))
        {
            for (int j = 0; j < self.room.physicalObjects.Length; j++)
            {
                for (int k = 0; k < self.room.physicalObjects[j].Count; k++)
                {
                    for (int l = 0; l < self.room.physicalObjects[j][k].bodyChunks.Length; l++)
                    {
                        if (UnityEngine.Random.value < RWCustom.Custom.LerpMap(self.Intensity, 0.5f, 1f, 0f, 0.5f) && (self.room.physicalObjects[j][k].bodyChunks[l].ContactPoint.x != 0 || self.room.physicalObjects[j][k].bodyChunks[l].ContactPoint.y != 0 || (self.room.GetTile(self.room.physicalObjects[j][k].bodyChunks[l].pos).AnyBeam && (!ModManager.PrecycleModule || self.cycle.preTimer <= 0))))
                        {
                            if (self.room.physicalObjects[j][k] is CopperSpear cSpear)
                            {
                                //randomly charges copper spears while in electric death
                                cSpear.sources.Add("sparks");
                                cSpear.Charge(UnityEngine.Random.Range(3f, 6f) * self.Intensity);
                                Log.LogMessage("charged by electric death");
                            }
                        }
                    }
                }
            }
        }
    }
    private static void ARZapper_ZapperContact(On.Watcher.ARZapper.orig_ZapperContact orig, ARZapper self, BodyChunk bc, Vector2 zapPos, Vector2 contactPoint)
    {
        if (bc.owner is CopperSpear cSpear)
        {
            cSpear.sources.Add("ARZapper");
            cSpear.Charge(UnityEngine.Random.Range(1f, 3f) / (cSpear.charges + 1));
            return;
        }
        orig(self, bc, zapPos, contactPoint);
    }

}
