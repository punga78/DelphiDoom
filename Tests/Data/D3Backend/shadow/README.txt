Scenarios of the parity harness of the light loop and of the stencil shadows (issue #255, slice 3):
Tools\Verifica\255\Build-Harness-StencilShadow.ps1 runs them on the REAL code (harness_stencilshadow.cpp: RB_ARB2_DrawInteractions,
RB_StencilShadowPass, RB_T_Shadow, RB_RenderDrawSurfChainWithFunction, R_Create*ShadowCache) and writes golden\<name>.golden.txt;
TTestD3BackendShadowParity runs them on TD3LightInteractionPass with the recording device.

One command per line; '#' lines and empty lines are skipped. Integers in decimal or 0x hexadecimal; a float in decimal or as
#XXXXXXXX (its 32 bits, exact on both sides).

  config units=N imageunits=N stencil=N wrap=0|1 depthbounds=0|1
                               glConfig (before any other command); wrap is EXT_stencil_wrap (tr.stencilIncr/Decr),
                               depthbounds glConfig.depthBoundsTestAvailable
  cvar <name> <value>          r_useStateCaching r_useScissor r_singleTriangle r_shadows r_useExternalShadows r_showShadows
                               r_shadowPolygonFactor r_shadowPolygonOffset r_useDepthBoundsTest r_useShadowVertexProgram
                               r_useTwoSidedStencil r_skipTranslucent
  view <viewport x1 y1 x2 y2> <scissor x1 y1 x2 y2> <mirror>
                               a new view (no spaces, no lights, the projection zero)
  projection <16 floats>       projectionMatrix of the view
  overbright <float>           backEnd.overBright (1 at the start)
  space <weaponHack> <modelDepthHack> <modelMatrix 16 floats> <modelViewMatrix 16 floats>
  light <local> <global> <translucent> <fog> <blend> <viewInsideLight> <viewSeesShadowPlaneBits> <scissor x1 y1 x2 y2>
        <origin x y z>         a view light: the number of its interactions (only counted: slice 5), its material is a
                               fog or blend light, globalLightOrigin
  shadow <global|local> <space> <scissor x1 y1 x2 y2> <zmin> <zmax> <viewInsideShadow> <shadowCapPlaneBits>
         <numShadowIndexesNoCaps> <numShadowIndexesNoFrontCaps> <vp|private|none>
                               a shadow of the last light, in its list (in order); vp: the shadow cache of
                               R_CreateVertexProgramShadowCache from the vert lines, private: R_CreatePrivateShadowCache
                               from the svert lines, none: no shadow cache
  idx <integers...>            the indexes of the last shadow
  vert <x> <y> <z>             a vertex of the surface of the last shadow (vp)
  svert <x> <y> <z> <w>        a shadow vertex of the last shadow (private)
  draw                         RB_ARB2_DrawInteractions of the view (the Delphi side takes the passes from TD3DrawViewPlan),
                               with the scissor of the view current and backEnd.depthFunc GLS_DEPTHFUNC_EQUAL
  default                      RB_SetDefaultGLState

The golden has "> " and the command for draw and default, then the GL lines of TGlCallEncoder, and
"PASS RB_ARB2_CreateDrawInteractions light=<index> list=<local|global|translucent|-> count=<surfaces> depthFunc=<bits>" for the
interactions (slice 5).
