{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the cvars of the copies and of the dynamic     }
{  images                                                                      }
{                                                                              }
{  The cvars that RB_CopyRender, idImage::CopyFramebuffer and                  }
{  RB_BindVariableStageImage read (slice 8 of docs\DOOM3_BACKEND_ARB2.md).     }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.DynamicImageSettings.Intf;

{$I DelphiDoom.D3Backend.inc}

interface

type
  /// <summary>The cvars of the copies of the frame buffer and of the cinematics, read at every call</summary>
  ID3DynamicImageSettings = interface
    ['{C41F7A08-3B95-4D62-A7E3-5F0B9D21E684}']
    /// <summary>r_skipCopyTexture (default false): RC_COPY_RENDER does nothing</summary>
    function SkipCopyTexture: Boolean;
    /// <summary>r_skipDynamicTextures (default false): a cinematic stage binds _default</summary>
    function SkipDynamicTextures: Boolean;
    /// <summary>g_lowresFullscreenFX (default false): every copy of the frame buffer is 512 x 512</summary>
    function LowResFullscreenFx: Boolean;
  end;

implementation

end.
