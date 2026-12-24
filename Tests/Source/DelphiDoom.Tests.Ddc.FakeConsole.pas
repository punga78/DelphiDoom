{******************************************************************************}
{                                                                              }
{  DelphiDoom: finta console di ddc (DUnitX)                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Ddc.FakeConsole;

{$I ..\..\Framework\Scripting\PascalScript\PascalScriptCodegen.inc}

interface

uses
  System.Classes,
  DelphiDoom.Ddc.Console.Intf;

type
  /// <summary>IDdcConsole che registra le righe scritte e le attese.</summary>
  TFakeConsole = class(TInterfacedObject, IDdcConsole)
  strict private
    FLines: TStringList;
    FWaits: Integer;
  public
    /// <summary>Prepara una console vuota.</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Registra la riga.</summary>
    procedure WriteLine(const AText: string);
    /// <summary>Conta l'attesa senza fermarsi.</summary>
    procedure WaitForKey;
    /// <summary>Le righe scritte.</summary>
    property Lines: TStringList read FLines;
    /// <summary>Quante volte si e' atteso un tasto.</summary>
    property Waits: Integer read FWaits;
  end;

implementation

constructor TFakeConsole.Create;
begin
  inherited Create;
  FLines := TStringList.Create;
end;

destructor TFakeConsole.Destroy;
begin
  FLines.Free;
  inherited;
end;

procedure TFakeConsole.WriteLine(const AText: string);
begin
  FLines.Add(AText);
end;

procedure TFakeConsole.WaitForKey;
begin
  Inc(FWaits);
end;

end.
