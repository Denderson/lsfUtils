using lsfUtils.CWTs;
using MoreSlugcats;
using System.Globalization;
using System.Linq;
using static lsfUtils.Plugin;

namespace lsfUtils.CreatureTags;

public static class CreatureFlagHooks
{
    public static void ApplyHooks()
    {
        On.AbstractCreature.setCustomFlags += AbstractCreature_setCustomFlags;
    }
    public static void AbstractCreature_setCustomFlags(On.AbstractCreature.orig_setCustomFlags orig, AbstractCreature self)
    {
        orig(self);
        foreach (string unrecognisedFlags in self.unrecognizedFlags)
        {
            Log.LogMessage("Reading unrecognised flags!");
            Log.LogMessage(unrecognisedFlags);
            string value = unrecognisedFlags?.ToLowerInvariant();

            if (value == null)
            {
                continue;
            }

            if (value.Contains("ripplehybrid"))
            {
                Log.LogMessage("Ripplehybrid check!");
                int rippleLayer = 1;
                bool rippleBoth = false;
                if (value.Contains(':') && value.Split(':').Length > 1 && int.TryParse(value.Split(':')[1], out rippleLayer))
                {
                    Log.LogMessage("Ripplehybrid layer override!");
                    if (rippleLayer == -1)
                    {
                        rippleBoth = true;
                        rippleLayer = 0;
                    }
                }
                RippleHybridHooks.RipplifyAbstractObject(self, rippleLayer, rippleBoth);
            }

            if (value.Contains("poisonimmune"))
            {
                Log.LogMessage("PoisonImmuneHooks check!");
                PoisonImmuneHooks.SetupPoisonImmune(self);
            }

            if (value.Contains("echoimmune"))
            {
                Log.LogMessage("EchoImmuneHooks check!");
                EchoImmuneHooks.SetupEchoImmune(self);
            }

            if (value.Contains("starving"))
            {
                Log.LogMessage("StarveTag check!");
                EchoImmuneHooks.SetupEchoImmune(self);
            }

            if (value.Contains("faction"))
            {
                if (value.Contains(':') && value.Split(':').Length > 1)
                {
                    string faction = value.Split(':')[1];
                    if (!string.IsNullOrEmpty(faction))
                    {
                        Factions.SetupFaction(self, value.Split(':')[1]);
                    }
                    else Log.LogMessage("Invalid faction!");
                }
            }
            if (value.Contains("flammability"))
            {
                Log.LogMessage("Flammability check!");
                int flammability = 2;
                char? sign = null;
                if (value.Contains('='))
                {
                    sign = '=';
                    Log.LogMessage("Override flammability!");
                }
                else if (value.Contains('+'))
                {
                    sign = '+';
                    Log.LogMessage("Add flammability!");
                }
                else if (value.Contains('-'))
                {
                    sign = '-';
                    Log.LogMessage("Subtract flammbility!");
                }

                if (sign == null) return;
                if (value.Split(sign.Value).Length > 1)
                int.TryParse(value.Split(sign.Value)[1], out flammability);
                flammability = RWCustom.Custom.IntClamp(flammability, 0, 4);

                Flammability.SetupCustomFlammability(self, flammability, sign);
            }
            if (self.realizedCreature is Watcher.FireSprite && value.Contains("electric"))
            {
                Log.LogMessage("Electric Sprite!");
                if (AbstractCreatureCWT.TryGetData(self, out var data)) data.electric = true;
            }
            if (self.realizedCreature is StowawayBug stowaway)
            {
                float num;
                if (float.TryParse(unrecognisedFlags, NumberStyles.Any, CultureInfo.InvariantCulture, out num))
                {
                    Plugin.Log.LogMessage("Attempting stowaway force awakening");
                    if (UnityEngine.Random.value < num)
                    {
                        Log.LogMessage("Success!");
                        stowaway.Stun(0); //this calls for the stun code, which forcibly awakens them, without actually stunning them
                    }
                }
            }
        }
    }
}