{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - what the MUSINFO library asks of the game              }
{  Copyright (C) 2004-2023 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.MusInfo.Services;

interface

uses
  DelphiDoom.MusInfo.Intf,
  DelphiDoom.Engine.Wad.Lumps.Intf;

type
  /// <summary>
  ///   The number of a song by its name and the text of the MUSINFO lump, as the game has them.
  ///   The text is the raw one, without the script preprocessor (as it has always been)
  /// </summary>
  TEngineMusInfoServices = class(TInterfacedObject, IMusInfoMusicResolver, IMusInfoTextSource)
  strict private
    FLumps: IEngineLumps;
  public
    /// <summary>
    ///   ALumps is the engine lump directory used to find the MUSINFO text; it is kept and queried at each call.
    ///   Raises EArgumentNilException if it is nil.
    /// </summary>
    constructor Create(const ALumps: IEngineLumps);
    /// <summary>
    ///   Returns the number of the song whose name is AUpperName by calling S_GetMusicNumForName of the sounds unit,
    ///   i.e. the index in the engine music table.
    /// </summary>
    function MusicNumberFor(const AUpperName: string): Integer;
    /// <summary>
    ///   Looks up the lump called AUpperName and, if found, returns True with its raw text in AText (without the
    ///   script preprocessor); otherwise returns False and AText is empty.
    /// </summary>
    function TryGetText(const AUpperName: string; out AText: string): Boolean;
  end;

implementation

uses
  System.SysUtils,
  sounds;

{ TEngineMusInfoServices }

constructor TEngineMusInfoServices.Create(const ALumps: IEngineLumps);
begin
  inherited Create;
  if not Assigned(ALumps) then
    raise EArgumentNilException.Create('ALumps');
  FLumps := ALumps;
end;

function TEngineMusInfoServices.MusicNumberFor(const AUpperName: string): Integer;
begin
  Result := TSoundsRoutines.S_GetMusicNumForName(AUpperName);
end;

function TEngineMusInfoServices.TryGetText(const AUpperName: string; out AText: string): Boolean;
var
  LLump: Integer;
begin
  LLump := FLumps.CheckNumForName(AUpperName);
  Result := LLump >= 0;
  if Result then
    AText := FLumps.TextOf(LLump)
  else
    AText := '';
end;

end.
