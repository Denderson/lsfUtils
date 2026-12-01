Shader "Futile/InactiveFireSpriteBody"
{
    Properties
    {
        _MainTex ("Texture", 2D) = "white" {}
    }
    SubShader
    {
        Tags { "Queue" = "Transparent" "IgnoreProjector" = "False" "RenderType" = "Transparent" }
        Blend SrcAlpha OneMinusSrcAlpha
        ZWrite Off
        Cull Off
        Pass
        {
            CGPROGRAM
            #pragma target 4.0
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"
            #include "_ShaderFix.cginc"
            #include "_Functions.cginc"
            #include "_RippleClip.cginc"
            #include "_TerrainMask.cginc"

            struct v2f
            {
                float4 pos      : SV_POSITION;
                float2 uv       : TEXCOORD0;
                float2 scrPos   : TEXCOORD1;
                float  time     : TEXCOORD2;
                float2 texCoord : TEXCOORD3;
                float4 clr      : COLOR;
            };

            sampler2D _MainTex;
            sampler2D _PalTex;
            sampler2D _NoiseTex;
            sampler2D _UniNoise;
            sampler2D _LevelTex;
            float4    _MainTex_ST;
            uniform float  _RAIN;
            uniform float4 _spriteRect;
            uniform float4 _inactiveBoxWormBody;

            v2f vert(appdata_full v)
            {
                v2f o;
                o.pos      = UnityObjectToClipPos(v.vertex);
                o.uv       = TRANSFORM_TEX(v.texcoord, _MainTex);
                o.scrPos   = ComputeScreenPos(o.pos).xy;
                o.texCoord = iLerp(_spriteRect.xy, _spriteRect.zw, o.scrPos);
                o.clr      = v.color;
                o.time     = (DecodeFloatRG(o.clr.xy) + _RAIN) * PI * 2 + o.clr.a;
                return o;
            }

            fixed4 frag(v2f i) : SV_Target
            {
                rippleClip(i.scrPos);
                fixed3 light = tex2D(_PalTex, float2(20 / 32.0, 5 / 8.0));
                fixed3 cyan = _inactiveBoxWormBody.xyz;
                fixed contour = 1;
                float t =i.time;
                float speed = saturate(iLerp(.4,1,i.clr.z));
                float unfold = saturate(iLerp(0,.2,i.clr.z));
                float2 cuv = i.uv*2-1;
                cuv *= 2-speed;
                float angle = atan2(cuv.x,cuv.y);

                fixed depth = tex2D(_LevelTex, i.texCoord).x;
                depth = AddTerrain(depth, i.texCoord, _spriteRect);
                depth = get_depth(depth);
                depth = saturate(iLerp(0,5,depth));

                float dent = smoothstep(1,0,abs(cuv.x));
                float wave = sin(cuv.y*(2+8*speed)+t*3+dent*1.6*speed);
                float len = length(cuv+fixed2(wave*speed*.25,speed*.25));
                float spiral = pulse(sin(len*8+angle*.5+t+_RAIN),.0,1);
                float glow = smoothstep(2-1*speed,0,len)-smoothstep(1-.5*speed,0,len);
                fixed circle = smoothstep(1,.93-speed,len);
                fixed ring = pulse(length(cuv+fixed2(0,.4)),.5+(sin(_RAIN*10)+sin(_RAIN*17.77+i.uv.y*4))*.1,.2);
                fixed edgeFade = smoothstep(.0,.2,(1-abs(cuv.x))*(1-abs(cuv.y)));
                fixed w = pulse(cuv.x*2+wave*2,0,2.)*circle*speed;
                fixed  core = step(len,.4);
                float foilCoord = i.uv.y*(.25+speed*2)+length(cuv*.5)*.6*(1-unfold);
                fixed3 foil = fixed4(sin(foilCoord*8+t*1)*.5+.5,sin(foilCoord*9+t*2)*.5+.5,sin(foilCoord*10+t*3)*.5+.5,1);

                contour = core*(1-unfold)+circle*saturate(.25-speed)+ring*(.25+speed*.25)+glow;
                contour*=depth;
                fixed3 col = max(cyan*.5+light*.5,cyan*.8);
                col = lerp(col,light*.1,core);
                col = lerp(col,cyan,dent*edgeFade);
                col = lerp(col,col*0.8+foil*.2,spiral);
                col = lerp(col,col*1.3,ring);
                col = lerp(col,col*.5+foil*.5,glow*speed);
                col = lerp(col,col+foil,glow);
                return fixed4(col,contour);
            }
            ENDCG
        }
    }
}