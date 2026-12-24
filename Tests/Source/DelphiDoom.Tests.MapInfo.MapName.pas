{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the names of the maps                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.MapInfo.MapName;

{$R-}
{$Q-}

interface

uses
  DUnitX.TestFramework, DelphiDoom.MapInfo.MapName;

type
  [TestFixture]
  [Category('mapinfo')]
  TTestMapInfoMapName = class
  strict private
    procedure CompareAll(const ARules: TMapNameRules; const AGame: Integer;
      const AMinimumLength: Integer);
  public
    [Test]
    procedure DovrebbeEssereUgualeAlVecchioCodiceDiDoomSuTuttiINomiBrevi;
    [Test]
    procedure DovrebbeEssereUgualeAlVecchioCodiceDiHereticSuTuttiINomiBrevi;
    [Test]
    procedure DovrebbeEssereUgualeAlVecchioCodiceDiStrifeSuTuttiINomiBrevi;
    [Test]
    procedure DovrebbeEssereUgualeAlVecchioCodiceDelComandoNewGame;
    [Test]
    procedure DovrebbeRifiutareUnNomeVuoto;
    [Test]
    procedure DovrebbeLasciareInvariatiIRisultatiSeIlNomeERifiutato;
    [Test]
    procedure DovrebbeDareINomiDelleMappe;
  end;

implementation

uses
  System.SysUtils;

// The routines of d_delphi the old code calls, copied as they were
function isdigit(const AC: Char): Boolean;
begin
  Result := CharInSet(AC, ['1', '2', '3', '4', '5', '6', '7', '8', '9', '0']);
end;

function IsIntegerInRange(const ATest, AI1, AI2: Integer): Boolean;
begin
  if AI1 < AI2 then
    Result := (ATest >= AI1) and (ATest <= AI2)
  else
    Result := (ATest >= AI2) and (ATest <= AI1);
end;

function strupper(const AText: string): string;
var
  LCh: Char;
  LL: Integer;
  LSource, LDest: PChar;
begin
  LL := Length(AText);
  SetLength(Result, LL);
  LSource := Pointer(AText);
  LDest := Pointer(Result);
  while LL <> 0 do
  begin
    LCh := LSource^;
    if (LCh >= 'a') and (LCh <= 'z') then
      Dec(LCh, 32);
    LDest^ := LCh;
    Inc(LSource);
    Inc(LDest);
    Dec(LL);
  end;
end;

function Pos1(const ASubs, AText: string): Boolean;
begin
  Result := Copy(AText, 1, Length(ASubs)) = ASubs;
end;

function CharPos(const ACh: Char; const AText: string): Integer;
begin
  Result := Pos(ACh, AText);
end;

function atoi(const AText: string): Integer;
var
  LCode: Integer;
  LRet2: Integer;
begin
  Val(AText, Result, LCode);
  if LCode <> 0 then
  begin
    LRet2 := 0;
    if Pos1('0x', AText) then
      Val('$' + Copy(AText, 3, Length(AText) - 2), LRet2, LCode)
    else if Pos1('-0x', AText) then
    begin
      Val('$' + Copy(AText, 4, Length(AText) - 3), LRet2, LCode);
      LRet2 := -LRet2;
    end
    else if CharPos('#', AText) = 1 then
      Val(Copy(AText, 2, Length(AText) - 1), LRet2, LCode);
    if LCode = 0 then
      Result := LRet2
    else
      Result := 0;
  end;
end;

type
  TOldGameMode = (shareware, registered, commercial, retail);

var
  gamemode: TOldGameMode;

// The old G_ValidateMapName of the three games, copied as they were
{$I old_mn.inc}

// The old code of G_CmdNewGame of Doom, Heretic and Strife that reads the arguments, copied as it was
{$I old_ca.inc}

{ TTestMapInfoMapName }

procedure TTestMapInfoMapName.CompareAll(const ARules: TMapNameRules; const AGame: Integer;
  const AMinimumLength: Integer);
const
  ALPHABET = 'EMAPemap019x#$ -+';
var
  LLength: Integer;
  LName: string;
  LCounters: array[1..6] of Integer;
  LIndex: Integer;
  LOldResult: Boolean;
  LNewResult: Boolean;
  LOldEpisode, LOldMap, LNewEpisode, LNewMap: Integer;
  LCarry: Boolean;
begin
  for LLength := AMinimumLength to 5 do
  begin
    for LIndex := 1 to 6 do
      LCounters[LIndex] := 1;
    repeat
      SetLength(LName, LLength);
      for LIndex := 1 to LLength do
        LName[LIndex] := ALPHABET[LCounters[LIndex]];

      LOldEpisode := -77;
      LOldMap := -77;
      case AGame of
        0: LOldResult := OldDoomValidateMapName(LName, @LOldEpisode, @LOldMap);
        1: LOldResult := OldHereticValidateMapName(LName, @LOldEpisode, @LOldMap);
      else
        LOldResult := OldStrifeValidateMapName(LName, @LOldEpisode, @LOldMap);
      end;
      LNewEpisode := -77;
      LNewMap := -77;
      LNewResult := TMapName.TryParse(LName, ARules, LNewEpisode, LNewMap);

      if (LOldResult <> LNewResult) or (LOldEpisode <> LNewEpisode) or (LOldMap <> LNewMap) then
        Assert.Fail(Format('"%s": vecchio %s %d %d, nuovo %s %d %d',
          [LName, BoolToStr(LOldResult, True), LOldEpisode, LOldMap,
          BoolToStr(LNewResult, True), LNewEpisode, LNewMap]));

      // the next name: the counters are the digits of a number in base Length(ALPHABET)
      LIndex := 1;
      repeat
        Inc(LCounters[LIndex]);
        LCarry := LCounters[LIndex] > Length(ALPHABET);
        if LCarry then
        begin
          LCounters[LIndex] := 1;
          Inc(LIndex);
        end;
      until (not LCarry) or (LIndex > LLength);
    until LIndex > LLength;
  end;
end;

procedure TTestMapInfoMapName.DovrebbeEssereUgualeAlVecchioCodiceDiDoomSuTuttiINomiBrevi;
begin
  // the old code of Doom reads outside of the string under three characters
  CompareAll(TMapName.DoomRules, 0, 3);
end;

procedure TTestMapInfoMapName.DovrebbeEssereUgualeAlVecchioCodiceDiHereticSuTuttiINomiBrevi;
begin
  CompareAll(TMapName.HereticRules, 1, 1);
end;

procedure TTestMapInfoMapName.DovrebbeEssereUgualeAlVecchioCodiceDiStrifeSuTuttiINomiBrevi;
begin
  CompareAll(TMapName.StrifeRules, 2, 1);
end;

procedure TTestMapInfoMapName.DovrebbeEssereUgualeAlVecchioCodiceDelComandoNewGame;
const
  ARGUMENTS1: array[0..23] of string = ('1', '7', '12', 'map05', 'MAP32', 'Map1', 'e1m3', 'E2M9',
    'e1m', 'E1M1x', '0x10', '#7', '-0x1', 'abc', 'MAP#5', ' 5', 'E', 'M', 'e9m9', 'MAP', 'e1', '$A',
    'MAP0x', '3.5');
  ARGUMENTS2: array[0..5] of string = ('', '3', '0', 'x', '12', '0x2');
var
  LArgument1, LArgument2: string;
  LOldEpisode, LOldMap, LNewEpisode, LNewMap: Integer;
  LNumbered: Boolean;
  LGame: Integer;
begin
  for LArgument1 in ARGUMENTS1 do
    for LArgument2 in ARGUMENTS2 do
      for LGame := 0 to 3 do
      begin
        LOldEpisode := -77;
        LOldMap := -77;
        // 0 Doom 2, 1 Doom episodes, 2 Heretic, 3 Strife
        case LGame of
          0:
            begin
              gamemode := commercial;
              OldDoomCmdNewGame(LArgument1, LArgument2, LOldEpisode, LOldMap);
            end;
          1:
            begin
              gamemode := retail;
              OldDoomCmdNewGame(LArgument1, LArgument2, LOldEpisode, LOldMap);
            end;
          2: OldHereticCmdNewGame(LArgument1, LArgument2, LOldEpisode, LOldMap);
        else
          OldStrifeCmdNewGame(LArgument1, LArgument2, LOldEpisode, LOldMap);
          LOldEpisode := 0; // Strife has no episodes
        end;
        LNumbered := LGame in [0, 3];
        TMapName.FromArguments(LNumbered, LArgument1, LArgument2, LNewEpisode, LNewMap);
        if LGame = 3 then
          LNewEpisode := 0;
        if (LOldEpisode <> LNewEpisode) or (LOldMap <> LNewMap) then
          Assert.Fail(Format('"%s" "%s" gioco %d: vecchio %d %d, nuovo %d %d',
            [LArgument1, LArgument2, LGame, LOldEpisode, LOldMap, LNewEpisode, LNewMap]));
      end;
end;

procedure TTestMapInfoMapName.DovrebbeRifiutareUnNomeVuoto;
var
  LEpisode, LMap: Integer;
begin
  Assert.IsFalse(TMapName.TryParse('', TMapName.DoomRules, LEpisode, LMap));
  Assert.IsFalse(TMapName.TryParse('E', TMapName.DoomRules, LEpisode, LMap));
  Assert.IsFalse(TMapName.TryParse('EM', TMapName.DoomRules, LEpisode, LMap));
end;

procedure TTestMapInfoMapName.DovrebbeLasciareInvariatiIRisultatiSeIlNomeERifiutato;
var
  LEpisode, LMap: Integer;
begin
  LEpisode := 5;
  LMap := 6;
  Assert.IsFalse(TMapName.TryParse('E9M1', TMapName.DoomRules, LEpisode, LMap));
  Assert.AreEqual(5, LEpisode);
  Assert.AreEqual(6, LMap);
end;

procedure TTestMapInfoMapName.DovrebbeDareINomiDelleMappe;
begin
  Assert.AreEqual('E2M7', TMapName.EpisodeName(2, 7));
  Assert.AreEqual('MAP05', TMapName.NumberedName(5));
  Assert.AreEqual('MAP32', TMapName.NumberedName(32));
end;

end.
