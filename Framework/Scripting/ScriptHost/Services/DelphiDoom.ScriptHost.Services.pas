{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - what a compiler and an interpreter of scripts use }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.Services;

{$I DelphiDoom.ScriptHost.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Logging.Intf,
  DelphiDoom.ScriptHost.Classes.Intf,
  DelphiDoom.ScriptHost.Constants.Intf,
  DelphiDoom.ScriptHost.Intf,
  DelphiDoom.ScriptHost.ScriptFunctionRegistry.Intf,
  DelphiDoom.ScriptHost.Services.Intf,
  DelphiDoom.ScriptHost.Source.Intf,
  DelphiDoom.ScriptHost.Types;

type
  /// <summary>The services of the scripts, as values given by the composition root</summary>
  TScriptHostServices = class(TInterfacedObject, IScriptHostServices)
  strict private
    FRegistry: IScriptFunctionRegistry;
    FClasses: IScriptClassCatalog;
    FConstants: IScriptConstantProvider;
    FSources: IScriptSourceProvider;
    FGameName: string;
    FGame: TScriptGame;
    FDefines: TFunc<TArray<string>>;
    FLog: ILog;
  public
    /// <summary>
    ///   ADefines is asked at every compilation (it may be nil: no defines): the engine learns
    ///   its parameters (-devparm) after it was composed. ALog may be nil: the warnings are lost
    /// </summary>
    /// <exception cref="EArgumentNilException">If a service is nil</exception>
    constructor Create(const ARegistry: IScriptFunctionRegistry; const AClasses: IScriptClassCatalog;
      const AConstants: IScriptConstantProvider; const ASources: IScriptSourceProvider;
      const AGameName: string; const AGame: TScriptGame; const ADefines: TFunc<TArray<string>>;
      const ALog: ILog = nil);
    /// <summary>
    /// Gives the registry of functions by script unit.
    /// </summary>
    function Registry: IScriptFunctionRegistry;
    /// <summary>
    /// Gives the catalog of classes that scripts see.
    /// </summary>
    function Classes: IScriptClassCatalog;
    /// <summary>
    /// Gives the provider of the constants of the SYSTEM unit.
    /// </summary>
    function Constants: IScriptConstantProvider;
    /// <summary>
    /// Gives the provider of included files and map scripts.
    /// </summary>
    function Sources: IScriptSourceProvider;
    /// <summary>
    /// Gives the game name as given at construction.
    /// </summary>
    function GameName: string;
    /// <summary>
    /// Gives the game the scripts run in.
    /// </summary>
    function Game: TScriptGame;
    /// <summary>
    /// Gives the names scripts can test with IFDEF, computed at each call.
    /// </summary>
    /// <returns>The names the callback returns, or nil if no callback was given.</returns>
    function Defines: TArray<string>;
    /// <summary>
    /// Gives the log for warnings of the compiler and the interpreter.
    /// </summary>
    /// <returns>The log, nil if none was given.</returns>
    function Log: ILog;
  end;

implementation

{ TScriptHostServices }

constructor TScriptHostServices.Create(const ARegistry: IScriptFunctionRegistry;
  const AClasses: IScriptClassCatalog; const AConstants: IScriptConstantProvider;
  const ASources: IScriptSourceProvider; const AGameName: string; const AGame: TScriptGame;
  const ADefines: TFunc<TArray<string>>; const ALog: ILog);
begin
  inherited Create;
  if not Assigned(ARegistry) then
    raise EArgumentNilException.Create('ARegistry');
  if not Assigned(AClasses) then
    raise EArgumentNilException.Create('AClasses');
  if not Assigned(AConstants) then
    raise EArgumentNilException.Create('AConstants');
  if not Assigned(ASources) then
    raise EArgumentNilException.Create('ASources');
  FRegistry := ARegistry;
  FClasses := AClasses;
  FConstants := AConstants;
  FSources := ASources;
  FGameName := AGameName;
  FGame := AGame;
  FDefines := ADefines;
  FLog := ALog;
end;

function TScriptHostServices.Registry: IScriptFunctionRegistry;
begin
  Result := FRegistry;
end;

function TScriptHostServices.Classes: IScriptClassCatalog;
begin
  Result := FClasses;
end;

function TScriptHostServices.Constants: IScriptConstantProvider;
begin
  Result := FConstants;
end;

function TScriptHostServices.Sources: IScriptSourceProvider;
begin
  Result := FSources;
end;

function TScriptHostServices.GameName: string;
begin
  Result := FGameName;
end;

function TScriptHostServices.Game: TScriptGame;
begin
  Result := FGame;
end;

function TScriptHostServices.Defines: TArray<string>;
begin
  if Assigned(FDefines) then
    Result := FDefines()
  else
    Result := nil;
end;

function TScriptHostServices.Log: ILog;
begin
  Result := FLog;
end;

end.
