Shader "Futile/SnowBoxWormOpenBox"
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
                contour = 0;
                i.uv*=.6f;
                i.uv+=.2f;
                // return 1;

                fixed3 headCol =  tex2D(_PalTex,float2(2.5/32.0, 7.5/8.0) )+tex2D(_PalTex,float2(0.5/32.0, 7.5/8.0) )*.3f;
                 dimCyan = headCol+cyan*.1;
                 shadow = max(headCol*.3,.01);
                 highlight = headCol+light*0.2;
                 color = headCol;

                float time = saturate(i.clr.w);
                // float time = i.clr.w;
                // time = fmod(_Time.y*.5,1);
                float circleTime = pow(time,2)*PI;

                float2 cuv = i.uv*2-1;
                cuv*=2;
                cuv.y +=.1;
                cuv.x*=1.3;
                cuv.y*=1.30;
                float2 holeUV = cuv*2;
                fixed len = step(length(fixed2(holeUV.x,saturate(holeUV.y+.3))),.99999);
                fixed len2 = smoothstep(1.3,.6,length(fixed2(holeUV.x,holeUV.y*.7-0.7)));
                float len3 = length(holeUV+fixed2(0,.3));
                fixed shaftTop = step(len3,.5);
                fixed shaftHole = step(len3,.4);
                fixed shaftLight = shaftHole*smoothstep(0,.4+i.clr.x*6,i.uv.y)*1.8*step(.0001,i.clr.x);
                fixed holeShadow = len*len2;
                fixed shaft = step(abs(holeUV.x),.5)*step(.11,holeUV.y+.3)*2;
                shaft *= len;
                fixed boxClose = saturate(iLerp(.85,1,time));
                boxClose*=boxClose;
                float2x2 rotation = rotate2d(-(circleTime*2)+.10);
                fixed circle = length(cuv*fixed2(1,1-boxClose*.35));
                cuv.y-=iLerp(0.4,1.2,circle)*(0.4-boxClose*1.4)*step(-1.34,cuv.y);
                cuv.y+= iLerp(.4,0.8,i.uv.y)*.5;
                fixed2 puv = mul(cuv,rotation);
                fixed planeOffset = .8-boxClose*.2;
                fixed planeSize = .35+boxClose*.03;
                fixed panelL = Square(puv+fixed2(planeOffset-0.5*boxClose,-puv.x*1.0*boxClose),planeSize);
                fixed circleL = step(length(puv+fixed2(planeOffset-0.5*boxClose,-puv.x*1.0*boxClose)),.25);
                fixed panelR = Square(puv-fixed2(planeOffset-0.5*boxClose,-puv.x*1.0*boxClose),planeSize);
                fixed circleR = step(length(puv-fixed2(planeOffset-0.5*boxClose,-puv.x*1.0*boxClose)),.25);
                fixed panelD = Square(puv*fixed2(1,1+.7*boxClose)-fixed2(0,planeOffset),planeSize+.1*boxClose);
                fixed panelU = Square(puv+fixed2(0,planeOffset),planeSize);
                cuv = mul(cuv-fixed2(0,.1),rotation);
                planeSize-=.02;
                fixed shadowL = Square(cuv+fixed2(planeOffset-0.5*boxClose,-puv.x*1.0*boxClose),planeSize);
                fixed shadowR = Square(cuv-fixed2(planeOffset-0.5*boxClose,-puv.x*1.0*boxClose),planeSize);
                fixed shadowD = Square(cuv*fixed2(1,1+.7*boxClose)-fixed2(0,planeOffset),planeSize+.1*boxClose);
                fixed shadowU = Square(cuv+fixed2(0,planeOffset),planeSize);

                fixed3 result = color*.6;
                result = lerp(result, color +color*(.3-(-1.1+i.uv.y*3)), shaft);
                result = lerp(result, color+light*(1-i.uv.y-.2)*.3, saturate(panelL+panelR+panelU+panelD));
                result = lerp(result, result*.83, saturate(circleL+circleR));
                result = lerp(result, highlight,shaftTop);
                result = lerp(result, shadow,shaftHole);
                result = lerp(result, cyan*light, shaftLight);
                contour += panelL+panelR+panelD+panelU+shadowL+shadowR+shadowD+shadowU+shaft+shaftTop+len2*len;
                contour = saturate(contour);

                return fixed4(result,contour);

                return fixed4(i.clr.xyz,i.clr.w);
			}
            ENDCG
		}
    }
}