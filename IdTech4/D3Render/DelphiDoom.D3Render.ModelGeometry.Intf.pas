{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the triangles of a model (contract)       }
{                                                                              }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.ModelGeometry.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.TriSurface.Intf;

type
  /// <summary>
  ///   A model whose surfaces have triangles. A model without this contract, or a surface without triangles (nil),
  ///   is decided on without geometry (the frontend keeps the whole surface and its shadow)
  /// </summary>
  ID3RenderModelGeometry = interface
    ['{0E5C9A73-41B8-4F26-9D0B-6A2E81C4F357}']
    /// <summary>The triangles of a surface, 0 .. NumSurfaces - 1, or nil</summary>
    function SurfaceGeometry(const AIndex: Integer): ID3TriSurface;
  end;

implementation

end.
