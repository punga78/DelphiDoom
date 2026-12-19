Scenarios of the parity harness of the backend (issue #255, slice 2): Tools\Verifica\255\Build-Harness-Backend.ps1 runs them on
the REAL code (harness_backend.cpp) and writes golden\<name>.golden.txt; TTestD3BackendParity runs them on TD3Backend.

One command per line; '#' lines and empty lines are skipped. Integers in decimal or 0x hexadecimal; a float in decimal or as
#XXXXXXXX (its 32 bits, exact on both sides).

  config units=N imageunits=N width=N height=N stencil=N   glConfig (before any other command that makes the backend)
  cvar <name> <value>          r_useStateCaching r_useScissor r_singleTriangle r_offsetfactor r_offsetunits r_lightScale
                               r_skipRender r_clear r_finish r_frontBuffer (the value is the rest of the line)
  offset <x> <y>               tr.viewportOffset
  image <name> <type> <texnum> an uploaded image: type 1 2D, 2 3D, 3 cube; _white and _alphaNotch are the images of every view
  material <name> <drawn> <coverage> <sort> <flags> <polygonOffset>
                               coverage 0 bad, 1 opaque, 2 perforated, 3 translucent; flags as materialFlags_t (2 polygon offset)
  stage <condition> <alphatest> <alphaRegister> <color0> <color1> <color2> <color3> <image|-> <texgen> <hasMatrix>
        <m00> <m01> <m02> <m10> <m11> <m12> <privatePolygonOffset>
                               a stage of the last material (registers by index; texgen as texgen_t)
  view <entities> <mirror> <viewport x1 y1 x2 y2> <scissor x1 y1 x2 y2>
                               a new view (no spaces, surfaces, lights, clip plane; the projection is zero)
  projection <16 floats>       projectionMatrix of the view
  clip <a> <b> <c> <d>         numClipPlanes 1 and clipPlanes[0]
  space <weaponHack> <modelDepthHack> <modelMatrix 16 floats> <modelViewMatrix 16 floats>
  light <material> <local> <global> <translucent> <fog> <blend> <registers...>
                               a view light: the number of its interactions (only their presence counts in slice 2)
  surf <space> <material> <scissor x1 y1 x2 y2> <ambientCache 0|1>
  regs <floats...>             the registers of the last surface
  idx <integers...>            the indexes of the last surface
  vert <x> <y> <z> <s> <t> [<nx> <ny> <nz>]   a vertex of the last surface (the rest of idDrawVert is zero)
  drawview                     RC_DRAW_VIEW of the view (the passes of TD3DrawViewPlan on the Delphi side)
  setbuffer <buffer> <frame>   RC_SET_BUFFER
  swap | nop                   RC_SWAP_BUFFERS | RC_NOP
  execute                      RB_ExecuteBackEndCommands of the commands given since the last one (a single RC_NOP if none)
  default                      RB_SetDefaultGLState
  dump                         STATE tmu=<currenttmu> bits=<glStateBits> types=<textureType of the 8 units>

The golden has "> " and the command for execute, default and dump, then the GL lines of TGlCallEncoder, PRINTF <text> for
common->Printf, PASS <function> for the passes of the later slices, GLimp_SwapBuffers() for the swap.
