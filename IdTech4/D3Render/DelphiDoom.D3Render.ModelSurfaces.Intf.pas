{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the surfaces of a model (contract)        }
{                                                                              }
{  What the frontend asks of the surfaces of a render model (NumSurfaces,      }
{  Surface without the vertices). Written for the repository.                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.ModelSurfaces.Intf;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.Frontend.Types;

type
  /// <summary>
  ///   The surfaces of a render model (idRenderModel::NumSurfaces, Surface). A model without this contract has no
  ///   surface to draw
  /// </summary>
  ID3RenderModelSurfaces = interface
    ['{4D61B0C2-7E35-4A18-9F2C-3B5E8D10A711}']
    /// <summary>The number of surfaces</summary>
    function NumSurfaces: Integer;
    /// <summary>A surface, 0 .. NumSurfaces - 1</summary>
    function Surface(const AIndex: Integer): TD3ModelSurface;
  end;

implementation

end.
