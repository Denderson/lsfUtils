Shader "Futile/ElectricFireSpriteWing"
{
	Properties
	{
		_MainTex ("Texture", 2D) = "white" {}
	}
	SubShader
	{
		Tags {"Queue"="Transparent" "IgnoreProjector"="False" "RenderType"="Transparent"}
		Blend SrcAlpha OneMinusSrcAlpha 
		ZWrite Off
		Lighting Off
		Cull Off 
		BindChannels 
		{
			Bind "Vertex", vertex
			Bind "texcoord", texcoord 
			Bind "Color", color 
		}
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

			struct appdata
			{
				float4 vertex : POSITION;
				float2 uv : TEXCOORD0;
			};

			struct v2f
			{
				float2 uv : TEXCOORD0;
				float4 pos : SV_POSITION;
				float2 scrPos : TEXCOORD1;
                float4 clr : COLOR0;
                float time : TEXCOORD2;
                float2 texCoord : TEXCOORD3;
			};
			sampler2D _MainTex;
            sampler2D _PalTex;
            sampler2D _NoiseTex;
            sampler2D _UniNoise;
            sampler2D _LevelTex;
			float4 _spriteRect;
			float4 _MainTex_ST;
			uniform float4 _electricBoxWormBody;
            float _RAIN;

			v2f vert (appdata_full v)
			{
				v2f o;
				o.pos = UnityObjectToClipPos (v.vertex);
				o.uv = TRANSFORM_TEX(v.texcoord, _MainTex);
                o.scrPos = ComputeScreenPos(o.pos).xy;
                o.texCoord = iLerp(_spriteRect.xy,_spriteRect.zw,o.scrPos);
				o.clr = v.color;
                o.time = (DecodeFloatRG(o.clr.xy)+_RAIN)*PI*2+o.clr.a;
				return o;
			}

            float angled(float pos, float tip){
                tip = clamp(tip,0.0001,.9999);
                return lerp(pos/tip,(-pos+1)/(1-tip), step(tip,pos));
            }

            fixed Square(float2 uv, float size){
                return step(abs(uv.x),size)*step(abs(uv.y),size);
            }

			fixed4 frag (v2f i) : SV_Target
            {
                rippleClip(i.scrPos);
                fixed3 color = i.clr.xyz;
                fixed3 light = tex2D(_PalTex,float2(20/32.0, 5/8.0) );
                fixed3 cyan = _electricBoxWormBody.xyz;
                fixed3 dimCyan = color+cyan*.1;
                fixed3 shadow = max(color*.3,.01);
                fixed3 highlight = color+light*0.2;
                fixed retraction = i.clr.w;
                fixed unRetraction = (1-retraction);
                fixed contour = 1;
                float t =i.time; 
                float speed = saturate(iLerp(.4,1,i.clr.z));
                float unfold = saturate(iLerp(0,.2,i.clr.z));
                float random = i.clr.w;


                fixed depth = tex2D(_LevelTex, i.texCoord).x;
                depth = AddTerrain(depth, i.texCoord, _spriteRect);
                depth = get_depth(depth);
                depth = saturate(iLerp(0,5,depth));

                float2 wingCoord =i.uv*2-1; 
                float glow = smoothstep(2,-0.4,length(wingCoord*fixed2(1.3,0.5)))*(1-i.uv.y)*1.5;
                float foilCoord = i.uv.y+length(wingCoord)*.6;
                fixed3 foil = fixed4(sin(foilCoord*8+t*1)*.5+.5,sin(foilCoord*9+t*2)*.5+.5,sin(foilCoord*10+t*3)*.5+.5,1);
                fixed noise = tex2D(_NoiseTex,wingCoord+fixed2(0,_RAIN+random)).x;
                fixed4 uniNoise = tex2D(_UniNoise,wingCoord*fixed2(.226,.125)+fixed2(random,_RAIN*.2));
                fixed4 skyNoise = tex2D(_UniNoise,i.texCoord*fixed2(1,0.5)*8 +fixed2(random,_RAIN*.085));
                fixed edgeFade = smoothstep(.0,.3,(1-abs(wingCoord.x))*(1-abs(wingCoord.y)));
                float dent = smoothstep(1,0,abs(wingCoord.x));
                float wave = sin(wingCoord.y*(2+8*speed)-t*2+dent*1.6*speed+random*111);
                float split = pulse(i.uv.y,0.6+unfold,.75);
                fixed specks = pulse(uniNoise.x,sin(_RAIN*2)*.5+.5,.1);
                fixed skySpecks = pulse(skyNoise.y,sin(_RAIN*1.3)*.5+.5,.1);
                fixed speedGlow = pulse(wingCoord.x,0-wave*.4,saturate(.85-i.uv.y*.4))*.4*speed;   
                glow*=split;
                wingCoord.x+=wave*i.uv.y*(0.5+.8*speed)*(1-split);
                split*=.5;
                split = (2-split)*split;

                float wng = pulse(wingCoord.x,0+split+noise*.2*split,.05+.15*split+speed*.2 )
                           +pulse(wingCoord.x,0-split-noise*.2*split,.05+.15*split+speed*.2 );
                           wng*=.8+unfold*.2;
                float wng2 = pulse(wingCoord.y-glow*4+.7,0.0-split-noise*.6*split,.05+.20*split+speed*.2 )
                            +pulse(wingCoord.y-glow*4,0-split-noise*.6*split,.05+.20*split+speed*.2 );
               wng2*=smoothstep(0.2,.6,glow)*.5;
               contour = ((glow*.8+wng+wng2+specks*.3*split+skySpecks*glow*.3+speedGlow)*edgeFade);
               contour *=depth;
               fixed3 col = max(cyan*.5+light*.5,cyan*.8);
               col = lerp(col,col*.8+foil*1.2,specks*.4*split+skySpecks*glow*.4);
               col = lerp(col,col*.9+foil,glow);
               col = lerp(col,foil,wng2);
               col = lerp(col,col*.9+foil*.3,speed);


                return fixed4(col,contour);


                return fixed4(i.clr.xyz,i.clr.w);
			}
            ENDCG
		}
    }
}