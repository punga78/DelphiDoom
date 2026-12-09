{******************************************************************************}
{                                                                              }
{  Prova: unit di esempio per il controllo dello stile                         }
{                                                                              }
{******************************************************************************}
unit U;

{$I Prova.inc}

interface

type
  /// <summary>Fixture</summary>
  [TestFixture]
  TTestFoo = class
  public
    [Setup]
    procedure Setup;
    [Test]
    procedure DovrebbeFareQualcosa;
    [TestCase('a', '1')]
    procedure DovrebbeFareAltro(AValue: Integer);
  end;

  /// <summary>Contratto</summary>
  IFoo = interface
    ['{00000000-0000-0000-0000-000000000000}']
    procedure Run;
  end;

implementation

end.
