{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - TD3ActorPain (idActor::Pain) }
{                                                                              }
{  The expected values come from Actor.cpp read by hand; the pain of an actor  }
{  with no animations has its parity in RadiusParity (scenario damage).        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.ActorPain;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Actor.Pain;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameActorPain = class
  strict private
    FPain: TD3ActorPain;
    FAnims: TArray<AnsiString>;
    function Input(const ATime, AHealth, ADamage: Integer): TD3PainInput;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    [TestCase('Piccolo', '90,snd_pain_small')]
    [TestCase('Medio', '60,snd_pain_medium')]
    [TestCase('Grande', '30,snd_pain_large')]
    [TestCase('Enorme', '10,snd_pain_huge')]
    procedure DovrebbeDareIlSuonoSecondoLaSalute(const AHealth: Integer; const ASound: string);
    [Test]
    procedure NonDovrebbeRipetereIlSuonoPrimaDelPainDelay;
    [Test]
    procedure NonDovrebbeDareLAnimazioneSenzaAllowPain;
    [Test]
    procedure NonDovrebbeDareLAnimazionePrimaDiPainTime;
    [Test]
    procedure NonDovrebbeDareLAnimazioneSottoLaSoglia;
    [Test]
    procedure DovrebbeDarePainSenzaAnimazioniDelModello;
    [Test]
    procedure DovrebbeScegliereLAnimazioneDelPrefisso;
    [Test]
    procedure DovrebbeScegliereLAnimazioneDelGruppoDiDanno;
    [Test]
    procedure NonDovrebbeUsareIlGruppoDelleGambe;
    [Test]
    procedure ClearPainDovrebbeRidareIlSuonoSubito;
  end;

implementation

uses
  System.SysUtils;

procedure TTestD3GameActorPain.Setup;
begin
  FPain := TD3ActorPain.Create;
  FAnims := nil;
end;

procedure TTestD3GameActorPain.TearDown;
begin
  FreeAndNil(FPain);
end;

function TTestD3GameActorPain.Input(const ATime, AHealth, ADamage: Integer): TD3PainInput;
var
  LAnims: TArray<AnsiString>;
begin
  LAnims := FAnims;
  Result := Default(TD3PainInput);
  Result.Time := ATime;
  Result.Health := AHealth;
  Result.Damage := ADamage;
  Result.PainDelay := 500;
  Result.AllowPain := True;
  Result.HasAnim :=
    function(AName: AnsiString): Boolean
    var
      LAnim: AnsiString;
    begin
      Result := False;
      for LAnim in LAnims do
        if LAnim = AName then
          Exit(True);
    end;
end;

procedure TTestD3GameActorPain.DovrebbeDareIlSuonoSecondoLaSalute(const AHealth: Integer; const ASound: string);
var
  LSound: AnsiString;
begin
  Assert.IsTrue(FPain.Pain(Input(0, AHealth, 10), LSound));
  Assert.AreEqual(ASound, string(LSound));
  Assert.AreEqual(500, FPain.DebounceTime);
end;

procedure TTestD3GameActorPain.NonDovrebbeRipetereIlSuonoPrimaDelPainDelay;
var
  LSound: AnsiString;
begin
  FPain.Pain(Input(1000, 80, 10), LSound);
  Assert.IsFalse(FPain.Pain(Input(1499, 70, 10), LSound));
  Assert.AreEqual('', string(LSound), 'no sound before the delay');
  Assert.IsTrue(FPain.Pain(Input(1500, 70, 10), LSound));
  Assert.AreEqual('snd_pain_medium', string(LSound));
  Assert.AreEqual(2000, FPain.DebounceTime);
end;

procedure TTestD3GameActorPain.NonDovrebbeDareLAnimazioneSenzaAllowPain;
var
  LInput: TD3PainInput;
  LSound: AnsiString;
begin
  LInput := Input(0, 80, 10);
  LInput.AllowPain := False;
  Assert.IsFalse(FPain.Pain(LInput, LSound));
  // the sound is played all the same
  Assert.AreEqual('snd_pain_small', string(LSound));
  Assert.AreEqual('', string(FPain.PainAnim));
end;

procedure TTestD3GameActorPain.NonDovrebbeDareLAnimazionePrimaDiPainTime;
var
  LInput: TD3PainInput;
  LSound: AnsiString;
begin
  LInput := Input(100, 80, 10);
  LInput.PainTime := 101;
  Assert.IsFalse(FPain.Pain(LInput, LSound));
  Assert.AreEqual('snd_pain_small', string(LSound));
end;

procedure TTestD3GameActorPain.NonDovrebbeDareLAnimazioneSottoLaSoglia;
var
  LInput: TD3PainInput;
  LSound: AnsiString;
begin
  LInput := Input(0, 80, 9);
  LInput.PainThreshold := 10;
  Assert.IsFalse(FPain.Pain(LInput, LSound));
  LInput := Input(1000, 70, 10);
  LInput.PainThreshold := 10;
  Assert.IsTrue(FPain.Pain(LInput, LSound), 'the threshold itself is enough');
end;

procedure TTestD3GameActorPain.DovrebbeDarePainSenzaAnimazioniDelModello;
var
  LInput: TD3PainInput;
  LSound: AnsiString;
begin
  LInput := Input(0, 80, 10);
  LInput.AnimPrefix := 'walk';
  LInput.DamageGroup := 'head';
  Assert.IsTrue(FPain.Pain(LInput, LSound));
  Assert.AreEqual('pain', string(FPain.PainAnim));
end;

procedure TTestD3GameActorPain.DovrebbeScegliereLAnimazioneDelPrefisso;
var
  LInput: TD3PainInput;
  LSound: AnsiString;
begin
  FAnims := ['walk_pain', 'pain_head'];
  LInput := Input(0, 80, 10);
  LInput.AnimPrefix := 'walk';
  Assert.IsTrue(FPain.Pain(LInput, LSound));
  Assert.AreEqual('walk_pain', string(FPain.PainAnim), 'no group: the pain of the prefix');
  LInput := Input(1000, 80, 10);
  LInput.AnimPrefix := 'walk';
  LInput.DamageGroup := 'head';
  Assert.IsTrue(FPain.Pain(LInput, LSound));
  // the original builds "<prefix>_pain_<group>" first, then "pain_<group>"
  Assert.AreEqual('pain_head', string(FPain.PainAnim));
end;

procedure TTestD3GameActorPain.DovrebbeScegliereLAnimazioneDelGruppoDiDanno;
var
  LInput: TD3PainInput;
  LSound: AnsiString;
begin
  FAnims := ['pain_chest'];
  LInput := Input(0, 80, 10);
  LInput.DamageGroup := 'chest';
  Assert.IsTrue(FPain.Pain(LInput, LSound));
  Assert.AreEqual('pain_chest', string(FPain.PainAnim));
end;

procedure TTestD3GameActorPain.NonDovrebbeUsareIlGruppoDelleGambe;
var
  LInput: TD3PainInput;
  LSound: AnsiString;
begin
  FAnims := ['pain_legs'];
  LInput := Input(0, 80, 10);
  LInput.DamageGroup := 'legs';
  Assert.IsTrue(FPain.Pain(LInput, LSound));
  Assert.AreEqual('pain', string(FPain.PainAnim));
end;

procedure TTestD3GameActorPain.ClearPainDovrebbeRidareIlSuonoSubito;
var
  LSound: AnsiString;
begin
  FPain.Pain(Input(1000, 80, 10), LSound);
  FPain.ClearPain;
  Assert.IsTrue(FPain.Pain(Input(1001, 80, 10), LSound));
  Assert.AreEqual('snd_pain_small', string(LSound));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameActorPain);

end.
