{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - where the UMAPINFO texts come from                     }
{  Copyright (C) 2004-2023 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.MapInfo.TextSource;

{$IFNDEF HEXEN}

interface

uses
  DelphiDoom.MapInfo.Intf,
  DelphiDoom.Scanner.Preprocessor.Intf,
  DelphiDoom.Engine.Wad.Lumps.Intf;

type
  /// <summary>
  ///   The texts of a map info lump from the WADs (the lumps of that name, joined) and from the
  ///   PAK file system, and the script preprocessor of the engine (#define, #include ...) that
  ///   cleans each of them
  /// </summary>
  TEngineMapInfoTextSource = class(TInterfacedObject, IMapInfoTextSource, IMapInfoTextFilter)
  strict private
    FPreprocessor: IScriptTextPreprocessor;
    FLumps: IEngineLumps;
    class procedure CollectText(const AText: string); static;
  public
    /// <summary>
    ///   Keeps APreprocessor, used by Filter, and ALumps, the lumps of the loaded WADs; raises EArgumentNilException
    ///   if either is nil.
    /// </summary>
    /// <param name="APreprocessor">The script preprocessor of Filter</param>
    /// <param name="ALumps">The lumps of the loaded WADs</param>
    constructor Create(const APreprocessor: IScriptTextPreprocessor; const ALumps: IEngineLumps);
    /// <summary>
    ///   Concatenates, separated by CR LF, the text of every lump whose name equals AUpperName and returns it as a
    ///   one element array, or nil when no such lump exists.
    /// </summary>
    function WadLumpTexts(const AUpperName: string): TArray<string>;
    /// <summary>
    ///   Collects with PAK_StringIterator the text of each matching file of the PAK file system for AFileName, one
    ///   array item per file, using a temporary class variable that is cleared before returning.
    /// </summary>
    function PakTexts(const AFileName: string): TArray<string>;
    /// <summary>
    ///   Runs AText through the script preprocessor (without the include handling flag) and returns the preprocessed
    ///   text for the map info parser.
    /// </summary>
    function Filter(const AText: string): string;
  end;

implementation

uses
  System.SysUtils,
  w_pak;

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TEngineMapInfoTextSourceData = class sealed
  public
    class var
      // PAK_StringIterator takes a plain procedure: what it gives is kept here until it returns
      GCollectedTexts: TArray<string>;
  end;

class procedure TEngineMapInfoTextSource.CollectText(const AText: string);
begin
  SetLength(TEngineMapInfoTextSourceData.GCollectedTexts, Length(TEngineMapInfoTextSourceData.GCollectedTexts) + 1);
  TEngineMapInfoTextSourceData.GCollectedTexts[High(TEngineMapInfoTextSourceData.GCollectedTexts)] := AText;
end;

const
  SPreprocessorMissing = 'TEngineMapInfoTextSource: the preprocessor is nil';

{ TEngineMapInfoTextSource }

constructor TEngineMapInfoTextSource.Create(const APreprocessor: IScriptTextPreprocessor;
  const ALumps: IEngineLumps);
begin
  inherited Create;
  if not Assigned(APreprocessor) then
    raise EArgumentNilException.Create(SPreprocessorMissing);
  if not Assigned(ALumps) then
    raise EArgumentNilException.Create('ALumps');
  FPreprocessor := APreprocessor;
  FLumps := ALumps;
end;

function TEngineMapInfoTextSource.WadLumpTexts(const AUpperName: string): TArray<string>;
var
  LIndex: Integer;
  LText: string;
begin
  // all the lumps of that name make one text
  LText := '';
  for LIndex := 0 to FLumps.Count - 1 do
    if FLumps.NameOf(LIndex) = AUpperName then
    begin
      if LText = '' then
        LText := FLumps.TextOf(LIndex)
      else
        LText := LText + #13#10 + FLumps.TextOf(LIndex);
    end;
  if LText = '' then
    Result := nil
  else
    Result := TArray<string>.Create(LText);
end;

function TEngineMapInfoTextSource.PakTexts(const AFileName: string): TArray<string>;
begin
  TEngineMapInfoTextSourceData.GCollectedTexts := nil;
  TPakRoutines.PAK_StringIterator(AFileName, @CollectText);
  Result := TEngineMapInfoTextSourceData.GCollectedTexts;
  TEngineMapInfoTextSourceData.GCollectedTexts := nil;
end;

function TEngineMapInfoTextSource.Filter(const AText: string): string;
begin
  Result := FPreprocessor.Preprocess(AText, False);
end;

{$ELSE}

interface

implementation

{$ENDIF}

end.
