Scenarios of the parity harness of the subviews, the copies of the frame buffer and the cinematics (issue #255, slice 8):
Tools\Verifica\255\Build-Harness-Subviews.ps1 runs them on the REAL code (harness_subviews.cpp: the whole RB_STD_DrawView of
slice 6 with RB_CopyRender, RB_BindVariableStageImage and the real idImage::CopyFramebuffer, UploadScratch, GetDownsize and
MakePowerOfTwo; only RB_ARB2_DrawInteractions is a stub) and writes golden\<name>.golden.txt; TTestD3BackendSubviewParity runs
them on TD3Backend with TD3ShaderPassImages, TD3VariableStageImages and TD3DynamicStageImages on TD3GlImage.

The grammar is the one of ..\shaderpasses\README.txt (itself ..\backend\README.txt), with these commands more:

  config maxsize=<n>           glConfig.maxTextureSize (the GetDownsize of the copies; default 2048)
  glimage <name> <w> <h>       an image whose texture the backend writes (_scratch, _scratch2, _currentRender, _cinematic or a
                               map of a remote stage): loaded with the next texture name (1, 2, 3...), 2D, upload size w x h,
                               as R_RGBA8Image leaves it (TD_HIGH_QUALITY, no down size); the Delphi side uploads it at once
                               and drops the calls (w and h powers of two)
  image _default|_black <type> <texnum>
                               globalImages->defaultImage and blackImage (the cinematics)
  cinematic <w> <h> <seed>     the last stage has a cinematic: ImageForTime writes CINEMATIC <ms> and gives w x h pixels (four
                               bytes each from s = s * 1103515245 + 12345, byte (s >> 16) & 255, s starting at seed + ms), or no
                               image when w is 0
  time <floatTime> <parm11>    viewDef->floatTime and renderView.shaderParms[11] of the view (the clock of the cinematics; the
                               sum is not rounded to a float before the product, as the x87 keeps it)
  capture <material> <stage> <w> <h>
                               the end of R_RemoteRender, R_MirrorRender or R_XrayRender for the stage (by its dynamic image:
                               _scratch, _scratch2, or the map of a remote stage), then RC_COPY_RENDER of a crop w x h at 0, 0
                               into the image the stage took
  copyrender <image|-> <x> <y> <w> <h>
                               RC_COPY_RENDER into an image ('-' none)
  cvar r_skipCopyTexture | r_skipDynamicTextures | g_lowresFullscreenFX

The copies and the uploads are written at the execute, with the cvars as they are then.
