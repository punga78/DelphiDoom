{******************************************************************************}
{                                                                              }
{  DelphiDoom: game data library - TGameWadComposer                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  The TWadWriter of the forks (AddData, AddString, AddSeparator), on top of   }
{  the WAD builder of Framework\Formati\Wad                                    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.GameData.WadComposer;

interface

uses
  System.SysUtils,
  DelphiDoom.Wad.Intf, DelphiDoom.GameData.Types, DelphiDoom.GameData.Intf;

type
  /// <summary>The lumps that a converter makes, kept in an IWadBuilder</summary>
  TGameWadComposer = class(TInterfacedObject, IGameWadComposer)
  strict private
    FBuilder: IWadBuilder;
  public
    /// <summary>Keeps the WAD builder that stores the lumps; raises EArgumentNilException when it is nil.</summary>
    /// <param name="ABuilder">Where the lumps go; EArgumentNilException when nil</param>
    constructor Create(const ABuilder: IWadBuilder);
    /// <summary>Returns the number of lumps held by the builder.</summary>
    function GetCount: Integer;
    /// <summary>Returns the name of the lump at AIndex.</summary>
    function GetLumpName(AIndex: Integer): string;
    /// <summary>Returns the data of the lump at AIndex.</summary>
    function GetLumpData(AIndex: Integer): TBytes;
    /// <summary>
    /// Appends a lump and returns its index; raises EGameDataException when the name is not valid (1 to 8 characters).
    /// </summary>
    function AddLump(const AName: string; const AData: TBytes): Integer;
    /// <summary>Appends an empty lump used as a marker (S_START, F_END, a level name).</summary>
    function AddMarker(const AName: string): Integer;
    /// <summary>Appends a text lump, one byte per character with characters above 255 cut to the low byte.</summary>
    function AddText(const AName, AText: string): Integer;
    /// <summary>Returns the index of the lump with that name as the builder reports it.</summary>
    function IndexOf(const AName: string): Integer;
    /// <summary>Returns the PWAD as bytes, with data aligned to 4 bytes and the directory at the end.</summary>
    function ToBytes: TBytes;
    /// <summary>Writes the PWAD to AFileName.</summary>
    procedure SaveToFile(const AFileName: string);
  end;

implementation

uses
  DelphiDoom.Wad.Types;

{ TGameWadComposer }

constructor TGameWadComposer.Create(const ABuilder: IWadBuilder);
begin
  inherited Create;
  if not Assigned(ABuilder) then
    raise EArgumentNilException.Create('ABuilder');
  FBuilder := ABuilder;
end;

function TGameWadComposer.GetCount: Integer;
begin
  Result := FBuilder.Count;
end;

function TGameWadComposer.GetLumpName(AIndex: Integer): string;
begin
  Result := FBuilder.LumpNames[AIndex];
end;

function TGameWadComposer.GetLumpData(AIndex: Integer): TBytes;
begin
  Result := FBuilder.LumpData[AIndex];
end;

function TGameWadComposer.AddLump(const AName: string; const AData: TBytes): Integer;
begin
  try
    Result := FBuilder.AddLump(AName, AData);
  except
    on E: EWadException do
      raise EGameDataException.CreateFmt(SGameDataBadLumpName, [AName]);
  end;
end;

function TGameWadComposer.AddMarker(const AName: string): Integer;
begin
  Result := AddLump(AName, nil);
end;

function TGameWadComposer.AddText(const AName, AText: string): Integer;
var
  LBytes: TBytes;
  LIndex: Integer;
begin
  SetLength(LBytes, Length(AText));
  for LIndex := 1 to Length(AText) do
    LBytes[LIndex - 1] := Byte(Ord(AText[LIndex]) and $FF);
  Result := AddLump(AName, LBytes);
end;

function TGameWadComposer.IndexOf(const AName: string): Integer;
begin
  Result := FBuilder.IndexOf(AName);
end;

function TGameWadComposer.ToBytes: TBytes;
begin
  Result := FBuilder.ToBytes;
end;

procedure TGameWadComposer.SaveToFile(const AFileName: string);
begin
  FBuilder.SaveToFile(AFileName);
end;

end.
