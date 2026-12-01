Shader "Futile/SeerHalo"
{
Properties 
	{
		_MainTex ("Base (RGB) Trans (A)", 2D) = "white" {}
	}
	
	Category 
	{
		Tags {"Queue"="Transparent" "IgnoreProjector"="True" "RenderType"="Transparent"}
		ZWrite Off
		Blend SrcAlpha OneMinusSrcAlpha 
		Fog { Color(0,0,0,0) }
		Lighting Off
		Cull Off

		BindChannels 
		{
			Bind "Vertex", vertex
			Bind "texcoord", texcoord 
			Bind "Color", color 
		}

		SubShader   
		{
			Pass 
			{
				
				
				
CGPROGRAM
#pragma target 3.0
#pragma vertex vert
#pragma fragment frag
#include "UnityCG.cginc"
#include "_ShaderFix.cginc"

#define TAU 6.28318530718
#define RING_COUNT 4
#define SLOT_COUNT 12

uniform float _RAIN;
uniform float _ActivateTime;
uniform float _SlotCount;
uniform float4 _SlotData[SLOT_COUNT];

static const float4 RADII = float4(0.40, 0.30, 0.20, 0.10);
static const float MAX_RADIUS = 0.45;

static const float OUT_TIME = 4.5;
static const float HOLD_TIME = 0.5;
static const float BACK_TIME = 2.5;

static const float THICKNESS = 0.004;
static const float RING_FADE_WIDTH = 0.10;
static const float CONNECTOR_ALPHA_MULT = 0.35;
static const float RING_REVEAL_START = 0.15;
static const float RING_REVEAL_END = 0.40;

static const float DOT_SIZE = 0.025;
static const fixed4 RING_COLOR = fixed4(0.529, 0.365, 0.184, 1.0);

struct v2f {
    float4  pos : SV_POSITION;
    float2  uv : TEXCOORD0;
    float4 clr : COLOR;
};

float4 _MainTex_ST;

v2f vert (appdata_full v)
{
    v2f o;
    o.pos = UnityObjectToClipPos (v.vertex);
    o.uv = TRANSFORM_TEX (v.texcoord, _MainTex);
    o.clr = v.color;
    return o;
}

float stroke(float dist, float width)
{
    float core = smoothstep(width, width * 0.3, dist);
    float glow = smoothstep(width * 4.0, 0.0, dist) * 0.22;
    return core + glow;
}

float ringAt(float2 uv, float2 center, float radius, float width)
{
    return stroke(abs(length(uv - center) - radius), width);
}

float crossAt(float2 uv, float2 center, float radius, float width)
{
    float2 p = uv - center;
    float d1 = abs(p.x - p.y) * 0.70710678;
    float d2 = abs(p.x + p.y) * 0.70710678;
    float inside = step(length(p), radius);
    return stroke(min(d1, d2), width) * inside;
}

float spokes(float2 uv, float innerR, float outerR, float count, float width, float rot)
{
    float r = length(uv);
    if (r < innerR || r > outerR) return 0.0;

    float a = atan2(uv.y, uv.x) + rot;
    float step_ = TAU / count;
    float m = fmod(a, step_);
    if (m < 0.0) m += step_;
    float angDist = min(m, step_ - m);

    return stroke(angDist * r, width);
}

float easeOutQuart(float x)
{
    float inv = 1.0 - x;
    return 1.0 - inv * inv * inv * inv;
}

float RingRadiusUniform(uint i)
{
    if (i == 0) return RADII.x;
    if (i == 1) return RADII.y;
    if (i == 2) return RADII.z;
    return RADII.w;
}

float cycleLen()
{
    return OUT_TIME + HOLD_TIME + BACK_TIME;
}

float2 ringState(uint i, float t)
{
    float radiusMax = RingRadiusUniform(i);
    float offset = MAX_RADIUS - radiusMax;

    float radius = 0.0;
    if (t < OUT_TIME)
    {
        float leadR = MAX_RADIUS * easeOutQuart(t / OUT_TIME);
        radius = clamp(leadR - offset, 0.0, MAX_RADIUS);
    }
    else if (t < OUT_TIME + HOLD_TIME)
    {
        radius = clamp(MAX_RADIUS - offset, 0.0, MAX_RADIUS);
    }
    else if (t < OUT_TIME + HOLD_TIME + BACK_TIME)
    {
        float rf = (t - OUT_TIME - HOLD_TIME) / BACK_TIME;
        float s = OUT_TIME * (1.0 - rf);
        float leadR = MAX_RADIUS * easeOutQuart(s / OUT_TIME);
        radius = clamp(leadR - offset, 0.0, MAX_RADIUS);
    }

    float alpha = smoothstep(0.0, RING_FADE_WIDTH, radius);
    return float2(radius, alpha);
}

float bandCount(uint layerIdx)
{
    if (layerIdx == 0) return 5.0;
    if (layerIdx == 1) return 4.0;
    if (layerIdx == 2) return 3.0;
    return 0.0;
}

float bandRot(uint layerIdx, float t)
{
    return ((layerIdx % 2u) == 0u) ? t * 0.2 : -t * 0.2;
}

half4 frag (v2f i) : SV_Target
{
    float2 uv = (i.uv - 0.5) * 2.0;

    float elapsed = _RAIN - _ActivateTime;
    if (elapsed < 0.0 || elapsed > cycleLen())
    {
        return half4(0, 0, 0, 0);
    }

    float t = elapsed;

    float thickness = THICKNESS;

    float radii[RING_COUNT];
    float alphas[RING_COUNT];
    for (uint r0 = 0; r0 < RING_COUNT; r0++)
    {
        float2 st = ringState(r0, t);
        radii[r0] = st.x;
        alphas[r0] = st.y;
    }

    float2 dotPos[SLOT_COUNT];
    float dotAlpha[SLOT_COUNT];
    uint slotCount = (uint)_SlotCount;

    for (uint s = 0; s < SLOT_COUNT; s++)
    {
        dotAlpha[s] = 0.0;
        if (s >= slotCount) continue;

        int layerSigned = (int)_SlotData[s].x;
        if (layerSigned < 0 || layerSigned >= RING_COUNT) continue;
        uint layer = (uint)layerSigned;

        float radiusMax = RingRadiusUniform(layer);
        float progress = (radiusMax > 0.0) ? radii[layer] / radiusMax : 0.0;
        float a = smoothstep(RING_REVEAL_START, RING_REVEAL_END, progress) * alphas[layer];
        if (a <= 0.001) continue;

        uint bandRef = (layer < (uint)(RING_COUNT - 1)) ? layer : layer - 1;
        float count = bandCount(bandRef);
        float spacing = TAU / count;
        float rot = bandRot(bandRef, elapsed);
        float cellf = fmod(_SlotData[s].y, count);
        float angle = (cellf + 0.5) * spacing - rot;

        dotPos[s] = radii[layer] * float2(cos(angle), sin(angle));
        dotAlpha[s] = a;
    }

    float mask = 0.0;

    for (uint r1 = 0; r1 < RING_COUNT; r1++)
    {
        if (alphas[r1] <= 0.001) continue;

        float ringVal = ringAt(uv, float2(0, 0), radii[r1], thickness);

        for (uint s2 = 0; s2 < SLOT_COUNT; s2++)
        {
            if (s2 >= slotCount) continue;
            if ((uint)_SlotData[s2].x != r1) continue;
            if (dotAlpha[s2] <= 0.001) continue;

            float d = length(uv - dotPos[s2]);
            float cut = smoothstep(DOT_SIZE, DOT_SIZE - thickness * 2.0, d);
            ringVal *= (1.0 - cut);
        }

        mask += ringVal * alphas[r1];
    }

    for (uint b = 0; b < RING_COUNT - 1; b++)
    {
        float innerR = min(radii[b], radii[b + 1]);
        float outerR = max(radii[b], radii[b + 1]);
        if (outerR - innerR <= 0.001) continue;

        float connAlpha = min(alphas[b], alphas[b + 1]);
        if (connAlpha <= 0.001) continue;

        mask += spokes(uv, innerR, outerR, bandCount(b), thickness, bandRot(b, elapsed))
            * connAlpha * CONNECTOR_ALPHA_MULT;
    }

    for (uint d0 = 0; d0 < SLOT_COUNT; d0++)
    {
        if (d0 >= slotCount) continue;
        if (dotAlpha[d0] <= 0.001) continue;

        float rad = DOT_SIZE * dotAlpha[d0];
        mask += ringAt(uv, dotPos[d0], rad, thickness) * dotAlpha[d0];

        if (_SlotData[d0].z > 0.5)
            mask += crossAt(uv, dotPos[d0], rad, thickness) * dotAlpha[d0];
    }

    mask = saturate(mask);
    fixed3 col = RING_COLOR.rgb * mask;
    return half4(col, mask) * i.clr.w;
}
ENDCG
				
				
				
			}
		} 
	}
}
