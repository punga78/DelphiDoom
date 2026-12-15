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
  DelphiDoom.IdLib.Core.Intf, DelphiDoom.MapFile.Proc.Intf, DelphiDoom.D3Render.World.Intf;

type
  /// <summary>Makes the render worlds</summary>
  TD3RenderFactory = class sealed
  public
    /// <summary>
    ///   A render world that reads the .proc files from the file system (renderSystem->AllocRenderWorld); the log
    ///   prints the messages and may be nil
    /// </summary>
    class function CreateWorld(const AFiles: IIdLibFileSystem; const ALog: IIdLibLog): ID3RenderWorld; overload; static;
    /// <summary>A render world over a reader of .proc files (the tests give one on a memory file system)</summary>
    class function CreateWorld(const AReader: IProcFileReader; const ALog: IIdLibLog): ID3RenderWorld; overload; static;
  end;

implementation

uses
  DelphiDoom.MapFile.Proc.Factory, DelphiDoom.D3Render.World;

{ TD3RenderFactory }

class function TD3RenderFactory.CreateWorld(const AFiles: IIdLibFileSystem; const ALog: IIdLibLog): ID3RenderWorld;
begin
  Result := CreateWorld(TProcFileFactory.CreateReader(AFiles, ALog), ALog);
end;

class function TD3RenderFactory.CreateWorld(const AReader: IProcFileReader; const ALog: IIdLibLog): ID3RenderWorld;
begin
  Result := TD3RenderWorld.Create(AReader, ALog);
end;

end.
