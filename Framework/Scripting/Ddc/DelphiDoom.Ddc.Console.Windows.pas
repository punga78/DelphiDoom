{******************************************************************************}
{                                                                              }
{  DelphiDoom: ddc - the console of Windows                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Ddc.Console.Windows;

{$I ..\PascalScript\PascalScriptCodegen.inc}

interface

uses
  SysUtils,
  DelphiDoom.Ddc.Console.Intf;

type
  /// <summary>
  ///   IDdcConsole on the standard output and on the keyboard of Windows. The state of a key is read through a
  ///   function, GetAsyncKeyState if none is given
  /// </summary>
  TDdcWindowsConsole = class(TInterfacedObject, IDdcConsole)
  strict private
    FKeyState: TFunc<Integer, SmallInt>;
  public
    /// <summary>Takes the function that reads the state of a key; nil means GetAsyncKeyState.</summary>
    constructor Create(const AKeyState: TFunc<Integer, SmallInt> = nil);
    /// <summary>Writes a line.</summary>
    procedure WriteLine(const AText: string);
    /// <summary>Returns when a key is pressed.</summary>
    procedure WaitForKey;
  end;

implementation

uses
  Windows;

{ TDdcWindowsConsole }

constructor TDdcWindowsConsole.Create(const AKeyState: TFunc<Integer, SmallInt>);
begin
  inherited Create;
  FKeyState := AKeyState;
  if not Assigned(FKeyState) then
    FKeyState :=
      function(AKey: Integer): SmallInt
      begin
        Result := GetAsyncKeyState(AKey);
      end;
end;

procedure TDdcWindowsConsole.WriteLine(const AText: string);
begin
  Writeln(AText);
end;

procedure TDdcWindowsConsole.WaitForKey;
var
  LKey: Byte;
begin
  while True do
    for LKey := 0 to 255 do
    begin
      // the first call clears the "pressed since the last call" bit
      FKeyState(LKey);
      if FKeyState(LKey) <> 0 then
        Exit;
    end;
end;

end.
