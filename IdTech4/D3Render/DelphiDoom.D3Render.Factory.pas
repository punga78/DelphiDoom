{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the factory                               }
{                                                                              }
{  The only place of the library that knows the concrete classes.             }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later (it       }
{  links units derived from the Doom 3 GPL source code)                        }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.Factory;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.MapFile.Proc.Intf, DelphiDoom.Decl.Intf, DelphiDoom.D3Render.Materials.Intf,
  DelphiDoom.D3Render.SurfaceCleanup.Intf, DelphiDoom.D3Render.World.Intf;

type
  /// <summary>Makes the render worlds and the materials of their frontend</summary>
  TD3RenderFactory = class sealed
  public
    /// <summary>
    ///   A render world that reads the .proc files from the file system (renderSystem->AllocRenderWorld); the log
    ///   prints the messages and may be nil. Without materials every material is a plain opaque one
    /// </summary>
    class function CreateWorld(const AFiles: IIdLibFileSystem; const ALog: IIdLibLog): ID3RenderWorld; overload; static;
    /// <summary>A render world over a reader of .proc files (the tests give one on a memory file system)</summary>
    class function CreateWorld(const AReader: IProcFileReader; const ALog: IIdLibLog): ID3RenderWorld; overload; static;
    /// <summary>A render world whose frontend finds its materials in <c>AMaterials</c></summary>
    class function CreateWorld(const AFiles: IIdLibFileSystem; const ALog: IIdLibLog;
      const AMaterials: ID3RenderMaterials): ID3RenderWorld; overload; static;
    /// <summary>A render world over a reader of .proc files with the materials given</summary>
    class function CreateWorld(const AReader: IProcFileReader; const ALog: IIdLibLog;
      const AMaterials: ID3RenderMaterials): ID3RenderWorld; overload; static;
    /// <summary>
    ///   A render world whose .proc surfaces have their triangles, cleaned by <c>ACleanup</c>: the frontend makes
    ///   the light triangles and the shadow volumes
    /// </summary>
    class function CreateWorld(const AReader: IProcFileReader; const ALog: IIdLibLog;
      const AMaterials: ID3RenderMaterials; const ACleanup: ID3SurfaceCleanup): ID3RenderWorld; overload; static;
    /// <summary>The same over the file system</summary>
    class function CreateWorld(const AFiles: IIdLibFileSystem; const ALog: IIdLibLog;
      const AMaterials: ID3RenderMaterials; const ACleanup: ID3SurfaceCleanup): ID3RenderWorld; overload; static;
    /// <summary>The materials of the declaration manager (declManager->FindMaterial)</summary>
    class function CreateDeclMaterials(const AFinder: IDeclFinder): ID3RenderMaterials; static;
    /// <summary>Every name a plain opaque material (drawn, lit, casting shadows, sort SS_OPAQUE)</summary>
    class function CreateDefaultMaterials: ID3RenderMaterials; static;
  end;

implementation

uses
  DelphiDoom.MapFile.Proc.Factory, DelphiDoom.D3Render.World, DelphiDoom.D3Render.DefaultMaterials,
  DelphiDoom.D3Render.DeclMaterials;

{ TD3RenderFactory }

class function TD3RenderFactory.CreateWorld(const AFiles: IIdLibFileSystem; const ALog: IIdLibLog): ID3RenderWorld;
begin
  Result := CreateWorld(TProcFileFactory.CreateReader(AFiles, ALog), ALog, CreateDefaultMaterials);
end;

class function TD3RenderFactory.CreateWorld(const AReader: IProcFileReader; const ALog: IIdLibLog): ID3RenderWorld;
begin
  Result := CreateWorld(AReader, ALog, CreateDefaultMaterials);
end;

class function TD3RenderFactory.CreateWorld(const AFiles: IIdLibFileSystem; const ALog: IIdLibLog;
  const AMaterials: ID3RenderMaterials): ID3RenderWorld;
begin
  Result := CreateWorld(TProcFileFactory.CreateReader(AFiles, ALog), ALog, AMaterials);
end;

class function TD3RenderFactory.CreateWorld(const AReader: IProcFileReader; const ALog: IIdLibLog;
  const AMaterials: ID3RenderMaterials): ID3RenderWorld;
begin
  Result := TD3RenderWorld.Create(AReader, ALog, AMaterials);
end;

class function TD3RenderFactory.CreateWorld(const AReader: IProcFileReader; const ALog: IIdLibLog;
  const AMaterials: ID3RenderMaterials; const ACleanup: ID3SurfaceCleanup): ID3RenderWorld;
begin
  Result := TD3RenderWorld.Create(AReader, ALog, AMaterials, ACleanup);
end;

class function TD3RenderFactory.CreateWorld(const AFiles: IIdLibFileSystem; const ALog: IIdLibLog;
  const AMaterials: ID3RenderMaterials; const ACleanup: ID3SurfaceCleanup): ID3RenderWorld;
begin
  Result := CreateWorld(TProcFileFactory.CreateReader(AFiles, ALog), ALog, AMaterials, ACleanup);
end;

class function TD3RenderFactory.CreateDeclMaterials(const AFinder: IDeclFinder): ID3RenderMaterials;
begin
  Result := TD3DeclMaterials.Create(AFinder);
end;

class function TD3RenderFactory.CreateDefaultMaterials: ID3RenderMaterials;
begin
  Result := TD3DefaultMaterials.Create;
end;

end.
