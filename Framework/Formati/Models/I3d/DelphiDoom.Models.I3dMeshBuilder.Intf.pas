{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - II3dMeshBuilder                             }
{  Copyright (C) 1995 by Noriaworks                                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.I3dMeshBuilder.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.Models.Types, DelphiDoom.Models.I3d.Types, DelphiDoom.Models.Intf,
  DelphiDoom.Models.I3dRenderTarget.Intf;

type
  /// <summary>
  ///   A target that keeps what is drawn instead of drawing it: the faces of a model become
  ///   triangles, with the matrices already applied, grouped by texture and color. The adapter of
  ///   a graphics API (or a software rasterizer) draws the batches with no knowledge of the format
  ///   of the models.
  /// </summary>
  II3dMeshBuilder = interface(II3dRenderTarget)
    /// <summary>Number of batches opened so far (one per distinct texture and color).</summary>
    ['{9D4F1B62-A735-4C08-8E21-3B6A0F5D7C94}']
    function GetBatchCount: Integer;
    /// <summary>Returns a copy of a batch with its triangle vertexes (three per triangle).</summary>
    /// <param name="AIndex">Zero based position in opening order.</param>
    /// <remarks>Raises EModelsException (SModelsI3dInvalidIndex) when out of range.</remarks>
    function GetBatch(const AIndex: Integer): TI3dMeshBatch;
    /// <summary>Sum over all batches of their vertex count divided by three.</summary>
    function GetTriangleCount: Integer;
    /// <summary>Forgets the batches, the matrices and the state: ready for another model</summary>
    procedure Clear;
    /// <summary>Number of batches; Batches accepts 0 to BatchCount - 1.</summary>
    property BatchCount: Integer read GetBatchCount;
    /// <summary>The batches in the order in which they were opened; EModelsException for a wrong index</summary>
    property Batches[const AIndex: Integer]: TI3dMeshBatch read GetBatch;
    /// <summary>The triangles of all the batches</summary>
    property TriangleCount: Integer read GetTriangleCount;
  end;

implementation

end.
