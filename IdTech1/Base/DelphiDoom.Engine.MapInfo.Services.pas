{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - what the UMAPINFO library asks of the game             }
{  Copyright (C) 2004-2023 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.MapInfo.Services;

{$IFNDEF HEXEN}

interface

uses
  DelphiDoom.MapInfo.Intf,
  DelphiDoom.Engine.Wad.Lumps.Intf;

type
  /// <summary>
  ///   The questions of the UMAPINFO parser, answered by the game: is a map name valid, does a
  ///   lump exist, which number has a music, which type an actor name, and the episode menu.
  ///   One class for several small interfaces: each user of the library sees only its own
  /// </summary>
  TEngineMapInfoServices = class(TInterfacedObject, IMapNameValidator, IMapLumpCatalog,
    IMapMusicResolver, IMapActorResolver, IMapEpisodeSink)
  strict private
    FLumps: IEngineLumps;
  public
    /// <summary>
    ///   Receives the lump directory of the engine, used to check that lumps exist. Raises EArgumentNilException when
    ///   ALumps is nil.
    /// </summary>
    constructor Create(const ALumps: IEngineLumps);
    /// <summary>
    ///   Asks G_ValidateMapName whether AName is a legal map name for the current game; used by the UMAPINFO parser.
    /// </summary>
    function IsValidMapName(const AName: string): Boolean;
    /// <summary>
    ///   Returns True when a lump called AName is in the loaded WAD directory.
    /// </summary>
    function LumpExists(const AName: string): Boolean;
    /// <summary>
    ///   Returns the index of the music called AName in the music table (S_GetMusicNumForName).
    /// </summary>
    function MusicNumberFor(const AName: string): Integer;
    /// <summary>
    ///   Returns the type number of the actor named AUpperName: first the table of built-in actor names compared in
    ///   upper case, then the mobj names of the info table (Info_GetMobjNumForName).
    /// </summary>
    function ActorTypeFor(const AUpperName: string): Integer;
    /// <summary>
    ///   Removes the episodes of the menu (M_ClearEpisodes) so UMAPINFO can define its own. Not compiled for Strife,
    ///   which has no episodes.
    /// </summary>
    procedure ClearEpisodes;
    /// <summary>
    ///   Adds an episode to the game menu with its first map, title picture, text and hot key (M_AddEpisode). Not
    ///   compiled for Strife.
    /// </summary>
    procedure AddEpisode(const AMapName, APicture, AText: string; AKey: Char);
  end;

implementation

uses
  System.SysUtils,
  d_delphi,
  g_game,
  info_common,
{$IFNDEF STRIFE}
  m_menu,
{$ENDIF}
  p_uactornames,
  sounds;

{ TEngineMapInfoServices }

constructor TEngineMapInfoServices.Create(const ALumps: IEngineLumps);
begin
  inherited Create;
  if not Assigned(ALumps) then
    raise EArgumentNilException.Create('ALumps');
  FLumps := ALumps;
end;

function TEngineMapInfoServices.IsValidMapName(const AName: string): Boolean;
begin
  Result := TGameRoutines.G_ValidateMapName(AName, nil, nil);
end;

function TEngineMapInfoServices.LumpExists(const AName: string): Boolean;
begin
  Result := FLumps.CheckNumForName(AName) >= 0;
end;

function TEngineMapInfoServices.MusicNumberFor(const AName: string): Integer;
begin
  Result := TSoundsRoutines.S_GetMusicNumForName(AName);
end;

function TEngineMapInfoServices.ActorTypeFor(const AUpperName: string): Integer;
var
  LIndex: Integer;
begin
  for LIndex := 0 to NUMACTORNAMES - 1 do
    if AUpperName = TDelphiRoutines.strupper(ActorNames[LIndex]) then
      Exit(LIndex);
  Result := TInfoCommonRoutines.Info_GetMobjNumForName(AUpperName);
end;

procedure TEngineMapInfoServices.ClearEpisodes;
begin
{$IFNDEF STRIFE}
  TMenuRoutines.M_ClearEpisodes;
{$ENDIF}
  // Strife has no episodes: the composition root does not give it as a sink
end;

procedure TEngineMapInfoServices.AddEpisode(const AMapName, APicture, AText: string; AKey: Char);
begin
{$IFNDEF STRIFE}
  TMenuRoutines.M_AddEpisode(AMapName, APicture, AText, AKey);
{$ENDIF}
end;

{$ELSE}

interface

implementation

{$ENDIF}

end.
