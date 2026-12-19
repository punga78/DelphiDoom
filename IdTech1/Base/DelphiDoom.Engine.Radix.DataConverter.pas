{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - RADIX.DAT as a WAD in memory                           }
{  Copyright (C) 2004-2024 by Jim Valavanis (original DelphiDoom, Rad-X)       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Radix.DataConverter;

interface

uses
  System.SysUtils,
  DelphiDoom.Logging.Intf, DelphiDoom.Radix.Editions, DelphiDoom.Engine.Wad.Converter.Intf,
  DelphiDoom.Engine.Radix.Edition.Intf;

type
  /// <summary>
  ///   The converter of Radix: a file with the signature of RADIX.DAT is translated by the library
  ///   IdTech1\Radix into the lumps of a WAD (Radix2WAD_Game of the old fork)
  /// </summary>
  TEngineRadixDataConverter = class(TInterfacedObject, IEngineWadConverter, IEngineRadixEdition)
  strict private
    FLog: ILog;
    FCrc32: Cardinal;
    FEdition: TRadixEdition;
    FActorDefinitions: TBytes;
    FEndScreens: TFunc<TRadixEdition, TBytes>;
    function FileCrc32(const AFileName: string): Cardinal;
  public
    /// <summary>
    ///   Keeps the log ALog (raises EArgumentNilException if nil) and the optional ACTORDEF text and end screen
    ///   provider that are added to the converted WAD. The edition starts unknown until a file is converted.
    /// </summary>
    /// <param name="ALog">Where the problems of the file go; EArgumentNilException when nil</param>
    /// <param name="AActorDefinitions">
    ///   The ACTORDEF text of the actors of Radix (RADIXDEF of the old fork, which had it inside
    ///   the program): it goes after the translated lumps as the lump ACTORDEF, so that the
    ///   engine reads it as the one of any WAD. Empty: no lump is added
    /// </param>
    /// <param name="AEndScreens">
    ///   The text screen shown when the game is left, for a release of RADIX.DAT (the old fork had
    ///   one for each inside the program): it goes in the WAD as the lump ENDOOM. Nil, or an
    ///   empty answer: no lump is added
    /// </param>
    constructor Create(const ALog: ILog; const AActorDefinitions: TBytes = nil;
      const AEndScreens: TFunc<TRadixEdition, TBytes> = nil);
    /// <summary>
    ///   Opens the file as a RADIX.DAT container and translates it to the lumps of a WAD returned in AWad. Returns
    ///   False if it is not a valid container. On success it computes the file CRC32 to find the edition, logs it,
    ///   and adds the ACTORDEF lump and the ENDOOM, ENDRADIX and DOSFONT lumps when those were supplied.
    /// </summary>
    function TryConvert(const AFileName: string; out AWad: TBytes): Boolean;
    /// <summary>
    ///   Returns the Radix edition recognized from the CRC32 of the last converted file; unknown until TryConvert
    ///   succeeds.
    /// </summary>
    function GetEdition: TRadixEdition;
    /// <summary>
    ///   Returns the CRC32 of the file read by the last successful TryConvert, or 0 before one.
    /// </summary>
    function GetCrc32: Cardinal;
  end;

implementation

uses
  System.Classes,
  DelphiDoom.MathCore.Crc32, DelphiDoom.GameData.Intf, DelphiDoom.Radix.Types, DelphiDoom.Radix.Intf, DelphiDoom.Radix.Factory,
  DelphiDoom.Radix.FontData;

const
  ACTOR_DEFINITIONS_LUMP = 'ACTORDEF';
  END_SCREEN_LUMP = 'ENDOOM';
  // the name that GAMEDEF of the *32.swd of Radix gives to the end screen
  END_SCREEN_RADIX_LUMP = 'ENDRADIX';
  END_SCREEN_FONT_LUMP = 'DOSFONT';

{ TEngineRadixDataConverter }

constructor TEngineRadixDataConverter.Create(const ALog: ILog; const AActorDefinitions: TBytes;
  const AEndScreens: TFunc<TRadixEdition, TBytes>);
begin
  inherited Create;
  if not Assigned(ALog) then
    raise EArgumentNilException.Create('ALog');
  FLog := ALog;
  FActorDefinitions := AActorDefinitions;
  FEndScreens := AEndScreens;
  FEdition := reUnknown;
end;

function TEngineRadixDataConverter.FileCrc32(const AFileName: string): Cardinal;
var
  LStream: TFileStream;
begin
  LStream := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
  try
    Result := TCrc32.CalculateStream(LStream);
  finally
    LStream.Free;
  end;
end;

function TEngineRadixDataConverter.GetEdition: TRadixEdition;
begin
  Result := FEdition;
end;

function TEngineRadixDataConverter.GetCrc32: Cardinal;
begin
  Result := FCrc32;
end;

function TEngineRadixDataConverter.TryConvert(const AFileName: string; out AWad: TBytes): Boolean;
var
  LContainer: IRadixContainer;
  LWad: IGameWadComposer;
  LEndScreen: TBytes;
begin
  AWad := nil;
  try
    LContainer := TRadixFactory.OpenContainer(AFileName);
  except
    on E: ERadixException do
      Exit(False);
  end;
  LWad := TRadixFactory.CreateTranslator(TRadixLumpNames.Doom).Translate(LContainer);
  FCrc32 := FileCrc32(AFileName);
  FEdition := TRadixEditions.FromCrc32(FCrc32);
  FLog.Info(Format('RADIX.DAT: %d lumps translated, CRC32 %s (%s)'#13#10,
    [LWad.Count, IntToHex(FCrc32, 8), TRadixEditions.Title(FEdition)]));
  if Length(FActorDefinitions) > 0 then
    LWad.AddLump(ACTOR_DEFINITIONS_LUMP, FActorDefinitions);
  if Assigned(FEndScreens) then
  begin
    LEndScreen := FEndScreens(FEdition);
    if Length(LEndScreen) > 0 then
    begin
      LWad.AddLump(END_SCREEN_LUMP, LEndScreen);
      LWad.AddLump(END_SCREEN_RADIX_LUMP, LEndScreen);
      // the font of the text screen: Rad-X had it inside the program, the engine reads a lump
      // (the *32.swd of Radix does not have it)
      LWad.AddLump(END_SCREEN_FONT_LUMP, TRadixFontData.SmallDosFont);
    end;
  end;
  AWad := LWad.ToBytes;
  Result := True;
end;

end.

