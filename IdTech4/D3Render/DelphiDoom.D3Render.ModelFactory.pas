{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the factory of the render models          }
{                                                                              }
{  The place that knows the concrete render models given to the entities.     }
{  Kept apart from TD3RenderFactory so that a caller of the world does not     }
{  need the MD5 library.                                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later (it       }
{  links units derived from the Doom 3 GPL source code)                        }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.ModelFactory;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.IdLib.Core.Intf, DelphiDoom.Models.Md5.Intf, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.Materials.Intf, DelphiDoom.D3Render.SurfaceCleanup.Intf;

type
  /// <summary>Makes the render models of the entities</summary>
  TD3RenderModelFactory = class sealed
  public
    /// <summary>An MD5 model posed by the joints of its entity (idRenderModelMD5)</summary>
    class function CreateMd5Model(const AModel: IMd5Model; const AMaterials: ID3RenderMaterials;
      const ALog: IIdLibLog): ID3RenderModel; static;
    /// <summary>A static model with the surfaces given</summary>
    class function CreateSurfaceModel(const AName: AnsiString;
      const ASurfaces: TArray<TD3ModelSurface>): ID3RenderModel; static;
    /// <summary>
    ///   The cleanup of the static surfaces made with Framework\Models, for TD3RenderFactory.CreateWorld: the surfaces
    ///   of the .proc models get their triangles (the log of the warnings may be nil)
    /// </summary>
    class function CreateSurfaceCleanup(const ALog: IIdLibLog): ID3SurfaceCleanup; static;
  end;

implementation

uses
  DelphiDoom.D3Render.Md5RenderModel, DelphiDoom.D3Render.SurfaceModel, DelphiDoom.D3Render.ModelsSurfaceCleanup;

{ TD3RenderModelFactory }

class function TD3RenderModelFactory.CreateMd5Model(const AModel: IMd5Model; const AMaterials: ID3RenderMaterials;
  const ALog: IIdLibLog): ID3RenderModel;
begin
  Result := TD3Md5RenderModel.Create(AModel, AMaterials, ALog);
end;

class function TD3RenderModelFactory.CreateSurfaceModel(const AName: AnsiString;
  const ASurfaces: TArray<TD3ModelSurface>): ID3RenderModel;
begin
  Result := TD3SurfaceModel.Create(AName, ASurfaces);
end;

class function TD3RenderModelFactory.CreateSurfaceCleanup(const ALog: IIdLibLog): ID3SurfaceCleanup;
begin
  Result := TD3ModelsSurfaceCleanup.Create(ALog);
end;

end.
