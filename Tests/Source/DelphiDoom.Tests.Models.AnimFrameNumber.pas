{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the 3D models library - the number of the frame        }
{  commands of a MODELDEF                                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Models.AnimFrameNumber;

{$I DelphiDoom.Models.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Models.Anim.Intf, DelphiDoom.Tests.Models.AnimSupport;

type
  /// <summary>The number after <c>frame</c> read by TModelDefParser (idDeclModelDef::ParseAnim)</summary>
  [TestFixture]
  [Category('Anim')]
  TTestModelDefFrameNumber = class
  strict private
    FFilesIntf: IInterface;
    FSourceIntf: IInterface;
    FLookupIntf: IInterface;
    FLog: TRecordingLog;
    FLogIntf: IInterface;
    FParser: IModelDefParser;
  public
    /// <summary>A parser on the synthetic cube</summary>
    [Setup]
    procedure Setup;
    /// <summary>Lets the parser and its fakes go</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>
    ///   <c>frame 79.1</c> of admin_railing_pinkyattack (def\map_admin.def): the original compares the whole subtype
    ///   of the token with TT_FLOAT, that a number with decimals never is, and truncates it without a warning
    /// </summary>
    [Test]
    procedure DovrebbeTroncareUnFotogrammaConIDecimaliSenzaAvviso;
  end;

implementation

uses
  DelphiDoom.Models.Anim.Types, DelphiDoom.Models.Anim.Factory, DelphiDoom.Models.Md5.Factory;

const
  SMesh = 'cube.md5mesh';
  SAnim = 'cube.md5anim';

procedure TTestModelDefFrameNumber.Setup;
var
  LFiles: TFakeFiles;
  LSource: TFakeModelDefSource;
  LLookup: TFakeGameLookup;
begin
  LFiles := TFakeFiles.Create;
  FFilesIntf := LFiles;
  LFiles.Put(SAnim, CubeAnimText);
  FLog := TRecordingLog.Create;
  FLogIntf := FLog;
  LLookup := TFakeGameLookup.Create;
  FLookupIntf := LLookup;
  LSource := TFakeModelDefSource.Create;
  FSourceIntf := LSource;
  LSource.AddModel(SMesh, TMd5Factory.CreateModelParser.Parse(CubeModelText, SMesh));
  FParser := TAnimFactory.CreateModelDefParser(LSource, TAnimFactory.CreateManager(LFiles, FLog), LLookup, FLog);
end;

procedure TTestModelDefFrameNumber.TearDown;
begin
  FParser := nil;
  FSourceIntf := nil;
  FLookupIntf := nil;
  FFilesIntf := nil;
  FLog := nil;
  FLogIntf := nil;
end;

procedure TTestModelDefFrameNumber.DovrebbeTroncareUnFotogrammaConIDecimaliSenzaAvviso;
var
  LDef: IModelDef;
  LCommand: TAnimFrameCommand;
begin
  LDef := FParser.Parse('monster',
    'model monster { mesh cube.md5mesh anim idle1 cube.md5anim { frame 2.1 sound snd_foo } }');
  Assert.AreEqual<Integer>(0, FLog.Count, FLog.Text);
  Assert.IsFalse(LDef.Defaulted);
  Assert.AreEqual<Integer>(1, LDef.GetAnimByIndex(1).FindFrameForFrameCommand(fcSound, LCommand));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestModelDefFrameNumber);

end.
