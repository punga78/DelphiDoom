{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the numbers of the programs       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.ArbProgramNumbers;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendArbProgramNumbers = class(TObject)
  public
    [Test]
    procedure DovrebbeRifiutareLaTabellaNil;
    [Test]
    procedure DovrebbeCercareIlProgrammaDelSuoBersaglio;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.D3Backend.ProgramNumbers.Intf,
  DelphiDoom.D3Backend.ArbProgramNumbers,
  DelphiDoom.Tests.D3Backend.FakeArbPrograms;

{ TTestD3BackendArbProgramNumbers }

procedure TTestD3BackendArbProgramNumbers.DovrebbeRifiutareLaTabellaNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3ArbProgramNumbers.Create(nil);
    end, EArgumentNilException);
end;

procedure TTestD3BackendArbProgramNumbers.DovrebbeCercareIlProgrammaDelSuoBersaglio;
var
  LPrograms: TTestD3BackendArbPrograms;
  LNumbers: ID3BackendProgramNumbers;
begin
  LPrograms := TTestD3BackendArbPrograms.Create;
  LNumbers := TD3ArbProgramNumbers.Create(LPrograms);
  Assert.AreEqual(Cardinal(100), LNumbers.ProgramNumber('heatHaze.vfp', False));
  Assert.AreEqual(Cardinal(101), LNumbers.ProgramNumber('heatHaze.vfp', True));
  // GL_VERTEX_PROGRAM_ARB, then GL_FRAGMENT_PROGRAM_ARB
  Assert.AreEqual('8620 heatHaze.vfp'#13#10'8804 heatHaze.vfp', LPrograms.Requests.Text.Trim);
end;

end.
