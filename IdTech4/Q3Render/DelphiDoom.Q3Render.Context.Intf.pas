{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer - the contract of an OpenGL context          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Context.Intf;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  DelphiDoom.Q3Render.Backend.Gl.Api;

type
  /// <summary>An OpenGL context that is current on the thread that made it, and goes with the last reference</summary>
  IQ3GlContext = interface
    ['{B6A1F0D3-82C4-4E59-9A17-3D5C8E20F6A4}']
    /// <summary>The calls on this context</summary>
    function GetApi: IQ3GlApi;
    /// <summary>Version, renderer and vendor, to be printed</summary>
    function Describe: string;
    /// <summary>GLimp_EndFrame: shows what was drawn in the back buffer; raises EQ3RenderException</summary>
    procedure Present;
  end;

implementation

end.
