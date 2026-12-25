{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the files of the OpenGL renderer opened as WADs        }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlRendererWadFiles;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Engine.Renderer.WadFiles.Intf;

type
  /// <summary>
  ///   IEngineRendererWadFiles of the OpenGL renderer: the text of the branch with OPENGL of W_AddFile
  ///   (w_wad.pas), the nodes of glBSP ('.GWA', written by D_AddFile) are a WAD
  /// </summary>
  TEngineGlRendererWadFiles = class(TInterfacedObject, IEngineRendererWadFiles)
  public
    /// <summary>True for '.GWA'</summary>
    function OpensAsWad(const AExtension: string): Boolean;
  end;

implementation

{ TEngineGlRendererWadFiles }

function TEngineGlRendererWadFiles.OpensAsWad(const AExtension: string): Boolean;
begin
  Result := AExtension = '.GWA';
end;

end.
