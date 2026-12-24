{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the types of the renderer of the frames        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.Renderer.Types;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Image.Types,
  DelphiDoom.D3Backend.Programs.Types;

type
  /// <summary>The members of glconfig_t that the renderer of the frames reads, in the three parts of the backend</summary>
  TD3BackendRendererConfig = record
    /// <summary>The state, the views and the passes</summary>
    Gl: TD3GlConfig;
    /// <summary>The uploads of the images</summary>
    Images: TD3ImageConfig;
    /// <summary>The loading of the ARB programs</summary>
    Programs: TD3ProgramConfig;
    /// <summary>
    ///   A context of the ARB2 path of AWidth x AHeight pixels: 8 texture units, 16 image units, an 8 bit stencil,
    ///   the stencil wrap, no depth bounds test, the image and program configuration of TD3ImageConfig.Make and
    ///   TD3ProgramConfig.Make
    /// </summary>
    class function Make(const AWidth, AHeight: Integer): TD3BackendRendererConfig; static;
  end;

  /// <summary>What one frame of the renderer did</summary>
  TD3BackendFrameStats = record
    /// <summary>The scenes given</summary>
    Scenes: Integer;
    /// <summary>The commands executed (set buffer, views and subviews, copies, swap)</summary>
    Commands: Integer;
    /// <summary>The draw view commands among them</summary>
    Views: Integer;
    /// <summary>
    ///   ED3BackendException met: a scene whose commands could not be made is left out, an execution that fails
    ///   leaves the rest of the frame undrawn
    /// </summary>
    Failures: Integer;
    /// <summary>The message of the first failure ('' without one)</summary>
    FirstFailure: string;
  end;

implementation

{ TD3BackendRendererConfig }

class function TD3BackendRendererConfig.Make(const AWidth, AHeight: Integer): TD3BackendRendererConfig;
const
  TEXTURE_UNITS = 8;
  TEXTURE_IMAGE_UNITS = 16;
begin
  Result.Gl := TD3GlConfig.Make(AWidth, AHeight, TEXTURE_UNITS, TEXTURE_IMAGE_UNITS);
  Result.Images := TD3ImageConfig.Make;
  Result.Programs := TD3ProgramConfig.Make;
end;

end.
