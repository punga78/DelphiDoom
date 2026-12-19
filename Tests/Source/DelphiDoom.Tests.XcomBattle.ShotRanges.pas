{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the ranges of a weapon that the accuracy on the    }
{  crosshair reads from the rules of an item                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{  (the library itself is derived from OpenXcom, GPL v3 or later)               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomBattle.ShotRanges;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Yaml.Types, DelphiDoom.Yaml.Intf, DelphiDoom.Yaml.Factory,
  DelphiDoom.XcomMod.RuleItem, DelphiDoom.XcomMod.ModOffsets, DelphiDoom.XcomMod.Types,
  DelphiDoom.XcomBattle.Services.Intf, DelphiDoom.XcomBattle.Types, DelphiDoom.XcomBattle.CrosshairAccuracy;

type
  [TestFixture]
  [Category('xcom-battle')]
  TTestXcomShotRanges = class
  strict private
    FOffsets: TXcomModOffsets;
    FRules: TXcomRuleItem;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeLeggereLeGittateDalleRegoleDellOggetto;
    [Test]
    procedure DovrebbeUsareLeGittateLetteNellaPrecisione;
    [Test]
    procedure DovrebbeSollevareEccezioneSeLeRegoleSonoNil;
  end;

implementation

type
  /// <summary>The sizes of the shared sets that the rules ask for</summary>
  TRangesSharedResources = class(TInterfacedObject, IXcomSharedResources)
  public
    function MaxSharedSounds(const ASet: string): Integer;
    function MaxSharedFrames(const ASet: string): Integer;
  end;

function TRangesSharedResources.MaxSharedSounds(const ASet: string): Integer;
begin
  Result := 20;
end;

function TRangesSharedResources.MaxSharedFrames(const ASet: string): Integer;
begin
  Result := 30;
end;

procedure TTestXcomShotRanges.Setup;
var
  LNode: IYamlNode;
begin
  FOffsets := TXcomModOffsets.Create([TXcomModData.Make('master', 0, 1000)], 0, TRangesSharedResources.Create);
  LNode := TYamlFactory.CreateParser.Load(YamlStringToText(
    '{type: STR_RIFLE, battleType: 1, clipSize: -1, maxRange: 80, aimRange: 30, snapRange: 15, autoRange: 7, ' +
    'minRange: 2, dropoff: 4}'));
  FRules := TXcomRuleItem.Create('STR_RIFLE');
  FRules.Load(LNode, FOffsets, 1);
end;

procedure TTestXcomShotRanges.TearDown;
begin
  FreeAndNil(FRules);
  FreeAndNil(FOffsets);
end;

procedure TTestXcomShotRanges.DovrebbeLeggereLeGittateDalleRegoleDellOggetto;
var
  LRanges: TXcomShotRanges;
begin
  LRanges := TXcomShotRanges.From(FRules);
  Assert.AreEqual(80, LRanges.MaxRange);
  Assert.AreEqual(30, LRanges.AimRange);
  Assert.AreEqual(15, LRanges.SnapRange);
  Assert.AreEqual(7, LRanges.AutoRange);
  Assert.AreEqual(2, LRanges.MinRange);
  Assert.AreEqual(4, LRanges.Dropoff);
end;

procedure TTestXcomShotRanges.DovrebbeUsareLeGittateLetteNellaPrecisione;
var
  LReading: TXcomAccuracyReading;
begin
  // distance 10 tiles: inside the aimed range of 30, no change
  LReading := TXcomCrosshairAccuracy.Evaluate(60, 100, BA_AIMEDSHOT, TXcomShotRanges.From(FRules), True);
  Assert.AreEqual(60, LReading.Value);
end;

procedure TTestXcomShotRanges.DovrebbeSollevareEccezioneSeLeRegoleSonoNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TXcomShotRanges.From(nil);
    end, EArgumentNilException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomShotRanges);

end.
