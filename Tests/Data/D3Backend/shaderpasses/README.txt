Scenarios of the parity harness of the shader passes (issue #255, slice 6): Tools\Verifica\255\Build-Harness-ShaderPasses.ps1
runs them on the REAL code (harness_shaderpasses.cpp: the whole RB_STD_DrawView with its shader passes, texgens, fog and blend
lights and light scale; only RB_ARB2_DrawInteractions is a stub) and writes golden\<name>.golden.txt;
TTestD3BackendShaderPassParity runs them on TD3Backend with TD3BackendFactory.CreateViewPasses.

The grammar is the one of ..\backend\README.txt, with these commands more:

  image _scratch|_scratch2|_currentRender|_fog|_fogEnter <type> <texnum>
                               the images of globalImages that the passes bind (the names choose them)
  upload <image> <width> <height>
                               the upload size of an image (only _currentRender is read: RB_SetProgramEnvironment)
  shader <hasAmbient> <portalSky> <suppressInSubview> <cull> <bumpStage>
                               the members of the last material that the shader passes read (default 1 0 0 0 -1; cull as
                               cullType_t, bumpStage the index of the stage GetBumpStage gives, -1 none)
  texgenregs <r0> <r1> <r2>    GetTexGenRegisters of the last material
  stagex <lighting> <drawStateBits> <vertexColor> <dynamic>
                               the last stage: stageLighting_t, the GLS_* bits, stageVertexColor_t, dynamicidImage_t
  newstage <vertexProgram> <fragmentProgram> <numVertexParms> <4 registers per parm...> <numImages> <image|-...>
                               the last stage has programs (the numbers of the programs; '-' a NULL image)
  vertx <x y z> <s t> <normal 3> <tangent0 3> <tangent1 3> <r g b a>
                               a whole vertex of the last surface
  eye <x> <y> <z>              renderView.vieworg of the view
  xray                         the view is an xray subview
  world <modelMatrix 16> <modelViewMatrix 16>
                               viewDef->worldSpace (the frustum of a fog light is drawn in it)
  entity <xrayIndex>           the last space has an entity with this xray index
  lightx <falloff|-> <fogPlane 4> <lightProject 4x4>
                               the last light: falloffImage, fogPlane and the four planes of lightProject
  frustum                      the last light has frustumTris (without fvert: no vertex cache, RB_FogPass returns)
  fvert <x> <y> <z>            a vertex of the frustum triangles; fidx <integers...> their indexes
  litsurf <global|local> <space> <material> <scissor x1 y1 x2 y2> <ambientSurface>
                               a lit surface of the last light (in this order in its chain), on the vertex cache of the
                               surface of index ambientSurface of the view (-1 none); litidx and litregs give its indexes
                               and registers
  cvar r_skipAmbient | r_skipPostProcess | r_skipNewAmbient | r_skipFogLights | r_skipBlendLights | r_skipLightScale

The fog and blend flags of the command light make its material a fog or a blend light. A material whose Texgen() is
TG_SKYBOX_CUBE gets its dynamic texture coordinates from R_SkyboxTexGen when the view is built (both sides compute them);
TG_WOBBLESKY_CUBE is not cut. idImage::CopyFramebuffer writes COPYFRAMEBUFFER <image> <x> <y> <w> <h> <oversized>.
