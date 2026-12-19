{******************************************************************************}
{                                                                              }
{  DelphiDoom: TableExport library - the shape of the generated tables         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.TableExport.InfoDataProfiles;

{$I DelphiDoom.TableExport.inc}

interface

uses
  DelphiDoom.TableExport.Types, DelphiDoom.TableExport.Profile, DelphiDoom.TableExport.InfoDataProfile;

type
  /// <summary>The profile of each game</summary>
  TExportInfoDataProfiles = class sealed
  strict private
    class function Text(const AName: string; AIndex: Integer): TExportInfoDataLine; static;
    class function Number(const AName: string; AField: TExportSoundField): TExportInfoDataLine; static;
    class function Boolean(const AName: string; AField: TExportSoundField): TExportInfoDataLine; static;
    class function Link: TExportInfoDataLine; static;
    class function Fixed(const AName, AValue: string): TExportInfoDataLine; static;
    class function DoomLikeSounds: TArray<TExportInfoDataLine>; static;
  public
    /// <summary>The profile of a game</summary>
    class function ForGame(AGame: TExportGame): TExportInfoDataProfile; static;
  end;

implementation

{ TExportInfoDataProfiles }

class function TExportInfoDataProfiles.Text(const AName: string; AIndex: Integer): TExportInfoDataLine;
begin
  Result := Default(TExportInfoDataLine);
  Result.Name := AName;
  Result.Kind := idText;
  Result.Index := AIndex;
end;

class function TExportInfoDataProfiles.Number(const AName: string; AField: TExportSoundField): TExportInfoDataLine;
begin
  Result := Default(TExportInfoDataLine);
  Result.Name := AName;
  Result.Kind := idNumber;
  Result.Index := Ord(AField);
end;

class function TExportInfoDataProfiles.Boolean(const AName: string; AField: TExportSoundField): TExportInfoDataLine;
begin
  Result := Default(TExportInfoDataLine);
  Result.Name := AName;
  Result.Kind := idBoolean;
  Result.Index := Ord(AField);
end;

class function TExportInfoDataProfiles.Link: TExportInfoDataLine;
begin
  Result := Default(TExportInfoDataLine);
  Result.Name := 'link';
  Result.Kind := idLink;
  Result.Index := Ord(sdLink);
end;

class function TExportInfoDataProfiles.Fixed(const AName, AValue: string): TExportInfoDataLine;
begin
  Result := Default(TExportInfoDataLine);
  Result.Name := AName;
  Result.Kind := idFixed;
  Result.Fixed := AValue;
end;

class function TExportInfoDataProfiles.DoomLikeSounds: TArray<TExportInfoDataLine>;
begin
  Result := [
    Text('name', Ord(stName)),
    Boolean('singularity', sdSingularity),
    Number('priority', sdPriority),
    Link,
    Number('pitch', sdPitch),
    Number('volume', sdVolume)
  ];
end;

class function TExportInfoDataProfiles.ForGame(AGame: TExportGame): TExportInfoDataProfile;
begin
  Result := Default(TExportInfoDataProfile);
  Result.Game := AGame;
  Result.MusicLines := [Text('name', Ord(mtName)), Text('mapname', Ord(mtMapName))];
  case AGame of
    TExportGame.Doom:
      begin
        Result.SoundLines := DoomLikeSounds;
        Result.MusicLines := Result.MusicLines + [Text('alias', Ord(mtAlias))];
      end;
    TExportGame.Heretic:
      Result.SoundLines := DoomLikeSounds;
    TExportGame.Hexen:
      // usefulness is -1 in the table of Hexen: the sounds are not loaded yet
      Result.SoundLines := [
        Text('tagname', Ord(stTagName)),
        Text('name', Ord(stName)),
        Number('priority', sdPriority),
        Fixed('usefulness', '-1'),
        Number('pitch', sdPitch),
        Number('numchannels', sdNumChannels),
        Boolean('changePitch', sdChangePitch)
      ];
    TExportGame.Strife:
      begin
        Result.SoundLines := DoomLikeSounds;
        Result.MusicLines := Result.MusicLines + [Text('alias', Ord(mtAlias))];
        Result.UnsignedFields := ['flags', 'flags_ex', 'flags2_ex'];
      end;
  end;
end;

end.
