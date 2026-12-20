Scenarios of the parity harness of the interactions (issue #255, slice 5): Tools\Verifica\255\Build-Harness-Interactions.ps1 runs
them on the REAL code (harness_interactions.cpp: RB_ARB2_DrawInteractions with its stencil shadows, RB_ARB2_CreateDrawInteractions,
RB_ARB2_DrawInteraction, RB_CreateSingleDrawInteractions, RB_SubmittInteraction, R_SetDrawInteraction,
RB_BakeTextureMatrixIntoTexgen, RB_DetermineLightScale) and writes golden\<name>.golden.txt; TTestD3BackendInteractionParity runs
them on TD3LightInteractionPass with TD3InteractionPass and the recording device.

One command per line; '#' lines and empty lines are skipped. Integers in decimal or 0x hexadecimal; a float in decimal or as
#XXXXXXXX (its 32 bits, exact on both sides).

  config units=N imageunits=N stencil=N wrap=0|1 depthbounds=0|1
                               glConfig (before any other command)
  cvar <name> <value>          the cvars of ..\shadow\README.txt, r_lightScale, r_skipInteractions, r_skipDiffuse,
                               r_skipSpecular, r_skipBump, r_testARBProgram
  image <name> <type> <texnum> an uploaded image (type 1 2D, 2 3D, 3 cube); _ambient, _normalCubeMap, _specularTable,
                               _specular2DTable, _black and _flat are the images of globalImages that the interactions bind
  material <name> <ambientLight> <fogLight> <blendLight>
  stage <condition> <lighting> <vertexColor> <color0> <color1> <color2> <color3> <image|-> <hasMatrix>
        <m00> <m01> <m02> <m10> <m11> <m12>
                               a stage of the last material: registers by index, lighting as stageLighting_t (0 ambient,
                               1 bump, 2 diffuse, 3 specular), vertexColor as stageVertexColor_t
  view <viewport x1 y1 x2 y2> <scissor x1 y1 x2 y2> <mirror>
                               a new view (no spaces, no lights, the projection and the eye zero)
  projection <16 floats>       projectionMatrix of the view
  eye <x> <y> <z>              renderView.vieworg
  space <weaponHack> <modelDepthHack> <modelMatrix 16 floats> <modelViewMatrix 16 floats>
  light <material> <viewInsideLight> <viewSeesShadowPlaneBits> <scissor x1 y1 x2 y2> <origin x y z> <falloff|->
        <registers...>         a view light: its shader, globalLightOrigin, falloffImage and shaderRegisters
  lightproject <16 floats>     lightProject[0..3] of the last light (S, T, Q, falloff; a b c d each)
  lit <local|global|translucent> <space> <material> <scissor x1 y1 x2 y2> <none|new|N>
                               a lit surface of the last light, in its list (in order): none no vertex cache, new the
                               litvert lines that follow, N the vertex cache of the lit surface N of the view (counted from 0
                               in the order of the lit lines)
  litregs <floats...>          the registers of the last lit surface
  litidx <integers...>         its indexes
  litvert <x y z> <s t> <normal 3> <tangent0 3> <tangent1 3> <r g b a>
                               a vertex of the last lit surface (new)
  shadow <global|local> <space> <scissor x1 y1 x2 y2> <zmin> <zmax> <viewInsideShadow> <shadowCapPlaneBits>
         <numShadowIndexesNoCaps> <numShadowIndexesNoFrontCaps> <vp|private|none>
                               a shadow of the last light (as ..\shadow\README.txt); shidx, shvert, shsvert give its indexes,
                               the vertexes of its surface (vp) and its shadow vertexes (private)
  draw                         RB_DetermineLightScale, then RB_ARB2_DrawInteractions of the view (the Delphi side takes the
                               passes from TD3DrawViewPlan), with no current space, the scissor of the view current and
                               backEnd.depthFunc GLS_DEPTHFUNC_EQUAL
  default                      RB_SetDefaultGLState
  dump                         STATE tmu=<currenttmu> bits=<glStateBits> types=<textureType of the 8 units>

The golden has "> " and the command for draw, default and dump, then the GL lines of TGlCallEncoder (a glDrawElements has the
fingerprints of the indexes and of every enabled client array: vertex, color, attributes 8..11), ERROR <text> for common->Error
and common->FatalError (the command stops there, the next one goes on).
