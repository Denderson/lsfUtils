Shader "Futile/SnowBoxWormBox"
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
			uniform float4 _snowBoxWormBody;
            float _RAIN;

			v2f vert (appdata_full v)
			{
				v2f o;
				o.pos = UnityObjectToClipPos (v.vertex);
				o.uv = TRANSFORM_TEX(v.texcoord, _MainTex);
                o.scrPos = ComputeScreenPos(o.pos).xy;
                o.texCoord = iLerp(_spriteRect.xy,_spriteRect.zw,o.scrPos);
				o.clr = v.color;
                o.time = _RAIN;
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
                fixed3 cyan = _snowBoxWormBody.xyz;
                fixed3 dimCyan = color+cyan*.1;
                fixed3 shadow = max(color*.3,.01);
                fixed3 highlight = color+light*0.2;
                fixed retraction = i.clr.w;
                fixed unRetraction = (1-retraction);
                fixed contour = 1;
                float2 centeredUv = i.uv*2-1;
                centeredUv.y*=1.5;
                centeredUv.y+=+.5;
                fixed len = step(length(fixed2(centeredUv.x,saturate(centeredUv.y-.5))),.99999);
                fixed len2 = smoothstep(1.2,.8,length(fixed2(centeredUv.x,centeredUv.y*.7-1.3)));
                fixed shaft = step(abs(centeredUv.x),.5)*len*len2;
                float2 topCoord=centeredUv;
                topCoord.y*=1.5;
                topCoord.y+=.5;
                float time = i.clr.w;
                float circleTime = time*PI;
                float2x2 rotation = rotate2d(-circleTime);
                topCoord = mul(topCoord,rotation);
                topCoord = abs(topCoord);
                topCoord*=1.4;
                fixed square = step(topCoord.x,1)*step(topCoord.y,1);
                fixed p1 = sin((time+1)*PI+PI*1.25);
                fixed p2 = sin((time+0.5)*PI+PI*1.25);
                fixed p3 = sin((time+0)*PI+PI*1.25);
                fixed p4 = sin((time-0.5)*PI+PI*1.25);
                fixed plane1 = (p2<p1)*step(centeredUv.x,p1)*step(p2,centeredUv.x);
                fixed plane2 = (p3<p2)*step(centeredUv.x,p2)*step(p3,centeredUv.x);
                fixed plane3 = (p4<p3)*step(centeredUv.x,p3)*step(p4,centeredUv.x);
                fixed l1 = saturate(iLerp(p1,p2,centeredUv.x));
                fixed l2 = saturate(iLerp(p2,p3,centeredUv.x));
                fixed l3 = saturate(iLerp(p3,p4,centeredUv.x));
                fixed h1 = lerp (p4,p1,l1);
                fixed h2 = lerp (p1,p2,l2);
                fixed h3 = lerp (p2,p3,l3);
                float2 coord = centeredUv.y*1.5+.5;
                plane1 *= step(h1,coord);
                plane2 *= step(h2,coord);
                plane3 *= step(h3,coord);
                plane1 *= step(coord,h1+1.8);
                plane2 *= step(coord,h2+1.8);
                plane3 *= step(coord,h3+1.8);

                fixed steamPort = length(centeredUv*float2(2,3)+fixed2(0,1));
                steamPort = step(steamPort,1);
                float sppl = length(centeredUv*float2(2,3)+fixed2(0,0.6));
                fixed steamPortPlane = step(sppl,1);
                steamPortPlane*=steamPort;
                steamPortPlane -= step(sppl,.3);

                float2 eyeHoleCoord = centeredUv;
                circleTime = (time*1.05-.025+.5)*PI;
                float sct=sin(circleTime);
                float cct=cos(circleTime)*.5;
                float2 eyeCoord = eyeHoleCoord + fixed2(sct,cct)*.5;
                eyeCoord.y-=.333;
                eyeHoleCoord+= fixed2(sct,cct)*.7;
                eyeHoleCoord.y-=.333;
                rotation = rotate2d(-circleTime);
                eyeHoleCoord = mul(eyeHoleCoord,rotation);
                eyeHoleCoord.y *=1.2;
                eyeCoord = mul(eyeCoord,rotation);
                eyeCoord.y *=1.5;
                float eyeSquish = sin((time)*PI);
                eyeHoleCoord.y *=1.2/eyeSquish;
                eyeCoord.y *=1.2/eyeSquish;
                fixed eyeHole = length(eyeHoleCoord);
                eyeHole = step(eyeHole,.55);
                eyeHole*=plane2;
                fixed eye = length(eyeCoord);
                eye = step(eye,.45);
                eye*=eyeHole;

                fixed mask = (square+plane1+plane2+plane3)*len+shaft+len*len2+eyeHole;
                mask = saturate(mask);
                fixed3 shaftCol = color*.8*smoothstep(1.6,.4,i.uv.y);
                fixed3 sides = color+light*0.4;
                fixed3 forward = color*0.7;
                fixed3 p1col = lerp(sides,forward,sin((time+.5)*PI));
                fixed3 p2col = lerp(sides,forward,sin(time*PI));
                fixed3 p3col = lerp(sides,forward,sin((time-.5)*PI));

                fixed3 result = shadow;
                result = lerp(result,shaftCol,shaft);
                result = lerp(result,p1col,plane1);
                result = lerp(result,p2col,plane2);
                result = lerp(result,p3col,plane3);
                result = lerp(result,highlight,square);
                result = lerp(result,p2col*.8,eyeHole);
                result = lerp(result,cyan,eye);
                result = lerp(result,forward,steamPort);
                result = lerp(result,highlight,steamPortPlane);

                return fixed4(result,mask);

                return fixed4(i.clr.xyz,i.clr.w);
			}
            ENDCG
		}
    }
}