{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the animation services of the game        }
{                                                                              }
{  Port of Doom 3 (id Software): idGameLocal::CallFrameCommand and the finds   }
{  of idAnimator::SetModel and idDeclModelDef (game\Game_local.cpp,            }
{  game\anim\Anim_Blend.cpp).                                                  }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.Animation;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf, DelphiDoom.DoomScript.EventDef, DelphiDoom.DoomScript.Machine,
  DelphiDoom.Models.Anim.Intf, DelphiDoom.Models.Manager.Intf, DelphiDoom.D3Game.Animation.Intf,
  DelphiDoom.D3Game.DeclModelDef.Intf, DelphiDoom.D3Game.ModelDefParsers.Intf;

type
  /// <summary>
  ///   The models and the animations of the game. It is made before the script machine, because the declarations of
  ///   type <c>model</c> need it when they are registered: <c>Attach</c> gives it the machine, and the reader of the
  ///   declarations is built at the first one that is parsed.
  ///   <para>The declaration manager keeps a reference to this object: <c>Detach</c> releases the manager and the files
  ///   (without it they would keep each other alive) and no declaration is read afterwards.</para>
  /// </summary>
  TD3Animation = class(TInterfacedObject, ID3Animation, ID3ModelDefParsers)
  strict private
    FFinder: IDeclFinder;
    FFiles: IIdLibFileSystem;
    FLog: IIdLibLog;
    FMachine: TDoomScriptMachine;
    FModels: IRenderModelManager;
    FAnims: IAnimManager;
    FParser: IModelDefParser;
    procedure BuildParser;
  public
    /// <summary>Over the declarations and the files of the game</summary>
    constructor Create(const AFinder: IDeclFinder; const AFiles: IIdLibFileSystem; const ALog: IIdLibLog);
    /// <summary>The script machine (not owned)</summary>
    procedure Attach(const AMachine: TDoomScriptMachine);
    /// <summary>Releases everything</summary>
    procedure Detach;
    /// <summary>The reader of the declarations; nil before <c>Attach</c> and after <c>Detach</c></summary>
    function GetParser: IModelDefParser;
    /// <summary>The definition of that name, nil if there is no declaration</summary>
    function FindModelDef(const AName: AnsiString): IModelDef;
    /// <summary>idEventDef::FindEvent</summary>
    function FindEvent(const AName: AnsiString): TDoomScriptEventDef;
    /// <summary>idGameLocal::CallFrameCommand (the thread is a new one each time)</summary>
    function CallFrameFunction(const AFunctionName: AnsiString; const AEntityNumber: Integer): Boolean;
    /// <summary>idGameLocal::CallObjectFrameCommand (the thread is a new one each time)</summary>
    function CallObjectFrameFunction(const AFunctionName: AnsiString; const AEntityNumber: Integer;
      const AEntityName: AnsiString): Boolean;
    /// <summary>The log of the game</summary>
    function GetLog: IIdLibLog;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Decl.Types, DelphiDoom.DoomScript.Defs, DelphiDoom.DoomScript.Thread,
  DelphiDoom.Models.Source.Intf, DelphiDoom.Models.Md5.Factory, DelphiDoom.Models.Manager.Factory,
  DelphiDoom.Models.Manager.Md5Loader, DelphiDoom.Models.Manager.DefSource, DelphiDoom.Models.Anim.Factory,
  DelphiDoom.DoomScript.ScriptObject, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.ModelFileSource,
  DelphiDoom.D3Game.ModelDefLookup;

const
  SMd5MeshExtension = 'md5mesh';
  SUnknownObjectFunction = 'Unknown function ''%s'' called for frame command on entity ''%s''';

constructor TD3Animation.Create(const AFinder: IDeclFinder; const AFiles: IIdLibFileSystem; const ALog: IIdLibLog);
begin
  inherited Create;
  FFinder := AFinder;
  FFiles := AFiles;
  FLog := ALog;
end;

procedure TD3Animation.Attach(const AMachine: TDoomScriptMachine);
begin
  FMachine := AMachine;
end;

procedure TD3Animation.Detach;
begin
  FParser := nil;
  FAnims := nil;
  FModels := nil;
  FMachine := nil;
  FFinder := nil;
  FFiles := nil;
  FLog := nil;
end;

procedure TD3Animation.BuildParser;
var
  LSource: IModelFileSource;
  LLoaders: IRenderModelLoaderTable;
  LFinder: IDeclFinder;
  LFindModelDef: TModelDefFinder;
begin
  LSource := TD3ModelFileSource.Create(FFiles);
  // only the md5mesh: the mesh of a MODELDEF is nothing else
  LLoaders := TRenderModelManagerFactory.CreateLoaderTable;
  LLoaders.Register(SMd5MeshExtension, TMd5RenderModelLoader.Create(LSource, TMd5Factory.CreateModelParser, FLog));
  FModels := TRenderModelManagerFactory.CreateManager(LSource, LLoaders, FLog);
  FModels.Init;
  FAnims := TAnimFactory.CreateManager(LSource, FLog);

  // a local: the closure must not keep this object
  LFinder := FFinder;
  LFindModelDef :=
    function(const AName: AnsiString; out ADefaulted: Boolean): IModelDef
    var
      LDecl: IDecl;
      LModelDecl: ID3DeclModelDef;
    begin
      Result := nil;
      ADefaulted := False;
      LDecl := LFinder.FindType(DECL_MODELDEF, AName, False);
      if Supports(LDecl, ID3DeclModelDef, LModelDecl) then
      begin
        ADefaulted := LDecl.GetState = dsDefaulted;
        Result := LModelDecl.GetModelDef;
      end;
    end;

  FParser := TAnimFactory.CreateModelDefParser(
    TRenderModelManagerFactory.CreateModelDefSource(FModels, LFindModelDef), FAnims,
    TD3ModelDefLookup.Create(FFinder, FMachine), FLog);
end;

function TD3Animation.GetParser: IModelDefParser;
begin
  if (not Assigned(FParser)) and Assigned(FMachine) then
    BuildParser;
  Result := FParser;
end;

function TD3Animation.FindModelDef(const AName: AnsiString): IModelDef;
var
  LModelDecl: ID3DeclModelDef;
begin
  Result := nil;
  if Assigned(FFinder) and Supports(FFinder.FindType(DECL_MODELDEF, AName, False), ID3DeclModelDef, LModelDecl) then
    Result := LModelDecl.GetModelDef;
end;

function TD3Animation.FindEvent(const AName: AnsiString): TDoomScriptEventDef;
begin
  Result := nil;
  if Assigned(FMachine) then
    Result := FMachine.Events.FindEvent(AName);
end;

function TD3Animation.CallFrameFunction(const AFunctionName: AnsiString; const AEntityNumber: Integer): Boolean;
var
  LThread: TDoomScriptThread;
  LFunction: TDoomScriptFunction;
begin
  if not Assigned(FMachine) then
    Exit(False);
  LFunction := FMachine.ScriptProgram.FindFunction(AFunctionName);
  Result := Assigned(LFunction);
  if not Result then
    Exit;
  LThread := FMachine.CreateThread;
  LThread.CallFunction(AEntityNumber, LFunction, True);
  LThread.Execute;
end;

function TD3Animation.CallObjectFrameFunction(const AFunctionName: AnsiString; const AEntityNumber: Integer;
  const AEntityName: AnsiString): Boolean;
var
  LObject: TDoomScriptObject;
  LFunction: TDoomScriptFunction;
  LThread: TDoomScriptThread;
begin
  if not Assigned(FMachine) then
    Exit(False);
  LFunction := nil;
  LObject := FMachine.Entities.ObjectOf(AEntityNumber);
  if Assigned(LObject) and LObject.HasObject then
    LFunction := LObject.GetFunction(AFunctionName);
  if not Assigned(LFunction) then
    raise ED3GameException.CreateFmt(SUnknownObjectFunction, [string(AFunctionName), string(AEntityName)]);
  LThread := FMachine.CreateThread;
  LThread.CallFunction(AEntityNumber, LFunction, True);
  LThread.Execute;
  Result := True;
end;

function TD3Animation.GetLog: IIdLibLog;
begin
  Result := FLog;
end;

end.
