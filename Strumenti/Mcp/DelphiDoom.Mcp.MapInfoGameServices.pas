{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - what the UMAPINFO parser asks of the game          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.MapInfoGameServices;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  DelphiDoom.MapInfo.MapName,
  DelphiDoom.MapInfo.Intf;

type
  /// <summary>
  ///   The services of the UMAPINFO parser without the engine: map names by the rules of the game
  ///   (TMapName), lumps among the names given, any music number 1, any thing name accepted (the
  ///   table of the things belongs to the engine: a wrong bossaction name is seen by game_run)
  /// </summary>
  TMcpMapInfoGameServices = class(TInterfacedObject, IMapNameValidator, IMapLumpCatalog, IMapMusicResolver,
    IMapActorResolver)
  strict private
    FRules: TMapNameRules;
    FLumps: TDictionary<string, Boolean>;
  public
    /// <summary>ARules are those of the game; ALumps the names of the lumps the game will have</summary>
    constructor Create(const ARules: TMapNameRules; const ALumps: TArray<string>);
    /// <summary>Frees the names</summary>
    destructor Destroy; override;
    /// <summary>True for a map name of the game</summary>
    function IsValidMapName(const AName: string): Boolean;
    /// <summary>True when a lump with that name is among those given</summary>
    function LumpExists(const AName: string): Boolean;
    /// <summary>Always 1: the number only matters to the engine</summary>
    function MusicNumberFor(const AName: string): Integer;
    /// <summary>Always 0: every name is accepted</summary>
    function ActorTypeFor(const AUpperName: string): Integer;
  end;

implementation

{ TMcpMapInfoGameServices }

constructor TMcpMapInfoGameServices.Create(const ARules: TMapNameRules; const ALumps: TArray<string>);
var
  LName: string;
begin
  inherited Create;
  FRules := ARules;
  FLumps := TDictionary<string, Boolean>.Create;
  for LName in ALumps do
    FLumps.AddOrSetValue(UpperCase(LName), True);
end;

destructor TMcpMapInfoGameServices.Destroy;
begin
  FLumps.Free;
  inherited Destroy;
end;

function TMcpMapInfoGameServices.IsValidMapName(const AName: string): Boolean;
var
  LEpisode: Integer;
  LMap: Integer;
begin
  Result := TMapName.TryParse(AName, FRules, LEpisode, LMap);
end;

function TMcpMapInfoGameServices.LumpExists(const AName: string): Boolean;
begin
  Result := FLumps.ContainsKey(UpperCase(AName));
end;

function TMcpMapInfoGameServices.MusicNumberFor(const AName: string): Integer;
begin
  Result := 1;
end;

function TMcpMapInfoGameServices.ActorTypeFor(const AUpperName: string): Integer;
begin
  Result := 0;
end;

end.
