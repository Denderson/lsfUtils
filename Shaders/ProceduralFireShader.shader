Shader "Futile/ProceduralFireShader"
{
    Properties
    {
        _MainTex ("Base", 2D) = "white" {}
    }

    SubShader
    {
        Tags
        {
            "Queue" = "Transparent"
            "IgnoreProjector" = "True"
            "RenderType" = "Transparent"
        }

        ZWrite Off
        Blend SrcAlpha One
        Cull Off

        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            sampler2D _MainTex;

            uniform float4 _FireCoreColor;
            uniform float4 _FireEdgeColor;

            struct appdata_t
            {
                float4 vertex : POSITION;
                float2 texcoord : TEXCOORD0;
                float4 color : COLOR;
            };

            struct v2f
            {
                float4 vertex : SV_POSITION;
                float2 texcoord : TEXCOORD0;
                float4 color : COLOR;
                float4 screenPos : TEXCOORD1;
            };

            v2f vert(appdata_t v)
            {
                v2f o;
                o.vertex = UnityObjectToClipPos(v.vertex);
                o.texcoord = v.texcoord;
                o.color = v.color;
                o.screenPos = ComputeScreenPos(o.vertex);
                return o;
            }

            float hash(float2 p)
            {
                return frac(sin(dot(p, float2(12.9898, 78.233))) * 43758.5453);
            }

            float noise(float2 p)
            {
                float2 i = floor(p);
                float2 f = frac(p);
                float2 u = f * f * (3.0 - 2.0 * f);

                return lerp(
                    lerp(hash(i + float2(0.0, 0.0)), hash(i + float2(1.0, 0.0)), u.x),
                    lerp(hash(i + float2(0.0, 1.0)), hash(i + float2(1.0, 1.0)), u.x),
                    u.y
                );
            }

            float fbm(float2 p)
            {
                float value = 0.0;
                value += noise(p) * 0.50;
                value += noise(p * 2.0) * 0.25;
                value += noise(p * 4.0) * 0.125;
                return value;
            }

            fixed4 frag(v2f i) : SV_Target
            {
                float life = saturate(i.color.a);
                
                float2 noiseUV = i.texcoord * 5.0; 
                noiseUV.y -= _Time.y * 4.5; // faster upward flow
                
                float2 warp = float2(noise(noiseUV), noise(noiseUV + float2(5.2, 1.3))) * 0.25;
                float n = fbm(noiseUV + warp);
                
                float2 centeredUV = i.texcoord - 0.5;
                
                centeredUV.x *= lerp(0.8, 2.5, i.texcoord.y); 
                
                float dist = length(centeredUV);
                
                float erosion = n * lerp(0.15, 0.7, 1.0 - life);
                float erodedDist = dist + erosion;
                
                float baseAlpha = smoothstep(0.45, 0.05, erodedDist);
                if (baseAlpha <= 0.01) discard;
                
                float3 coreColor = _FireCoreColor.rgb;
                float3 edgeColor = _FireEdgeColor.rgb;
                
                float3 fluidColor = lerp(edgeColor, coreColor, pow(baseAlpha, 1.5));
                
                float3 finalGlow = i.color.rgb * fluidColor * 1.2;
                
                float stackingDampener = lerp(0.4, 1.0, 1.0 - life);
                
                return fixed4(finalGlow, baseAlpha * life * stackingDampener);
            }
            ENDCG
        }
    }
}