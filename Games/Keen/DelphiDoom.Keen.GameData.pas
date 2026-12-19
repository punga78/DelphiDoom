{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the opened data of the game                       }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.GameData;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, DelphiDoom.Keen.Intf, DelphiDoom.Keen.ChunkSource.Intf, DelphiDoom.Keen.GameData.Intf,
  DelphiDoom.Keen.Graphics.Intf, DelphiDoom.Keen.MapSource.Intf;

type
  /// <summary>Graphics, maps and audio of the game, each with its own header and dictionary</summary>
  TKeenGameData = class(TInterfacedObject, IKeenGameData)
  strict private
    FGraphics: IKeenGraphics;
    FMaps: IKeenMapSource;
    FAudio: IKeenChunkSource;
  public
    /// <summary>Creates the game data from the graphics, map and audio sources.</summary>
    constructor Create(const AGraphics: IKeenGraphics; const AMaps: IKeenMapSource;
      const AAudio: IKeenChunkSource);
    /// <summary>Returns the graphics service.</summary>
    function GetGraphics: IKeenGraphics;
    /// <summary>Returns the map source.</summary>
    function GetMaps: IKeenMapSource;
    /// <summary>Returns the audio chunk source.</summary>
    function GetAudio: IKeenChunkSource;
  end;

implementation

{ TKeenGameData }

constructor TKeenGameData.Create(const AGraphics: IKeenGraphics; const AMaps: IKeenMapSource;
  const AAudio: IKeenChunkSource);
begin
  inherited Create;
  if not Assigned(AGraphics) then
    raise EArgumentNilException.Create('AGraphics');
  if not Assigned(AMaps) then
    raise EArgumentNilException.Create('AMaps');
  if not Assigned(AAudio) then
    raise EArgumentNilException.Create('AAudio');
  FGraphics := AGraphics;
  FMaps := AMaps;
  FAudio := AAudio;
end;

function TKeenGameData.GetGraphics: IKeenGraphics;
begin
  Result := FGraphics;
end;

function TKeenGameData.GetMaps: IKeenMapSource;
begin
  Result := FMaps;
end;

function TKeenGameData.GetAudio: IKeenChunkSource;
begin
  Result := FAudio;
end;

end.
