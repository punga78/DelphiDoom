{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - a fake input for the mouse of the    }
{  selection                                                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.SelectInput;

{$I DelphiDoom.War.inc}

interface

uses
  DelphiDoom.War.Ui.Types, DelphiDoom.War.Ui.Intf;

type
  /// <summary>An input for the mouse: the left button held, just pressed or just released, Control, and the position</summary>
  TSelectInput = class(TInterfacedObject, IWarUiInput)
  public
    X: Single;
    Y: Single;
    Held: Boolean;
    Pressed: Boolean;
    Released: Boolean;
    CtrlHeld: Boolean;
    /// <summary>True for the left button while Held is set.</summary>
    function IsButtonHeld(AButton: TWarMouseButton): Boolean;
    /// <summary>True for the left button while Pressed is set.</summary>
    function IsButtonJustPressed(AButton: TWarMouseButton): Boolean;
    /// <summary>True for the left button while Released is set.</summary>
    function IsButtonJustReleased(AButton: TWarMouseButton): Boolean;
    /// <summary>True for Control while CtrlHeld is set.</summary>
    function IsKeyHeld(AKey: TWarKey): Boolean;
    /// <summary>No key is pressed.</summary>
    function IsKeyJustPressed(AKey: TWarKey): Boolean;
    /// <summary>No key is released.</summary>
    function IsKeyJustReleased(AKey: TWarKey): Boolean;
    /// <summary>The X set by the test.</summary>
    function GetPositionX: Single;
    /// <summary>The Y set by the test.</summary>
    function GetPositionY: Single;
  end;

implementation

{ TSelectInput }

function TSelectInput.IsButtonHeld(AButton: TWarMouseButton): Boolean;
begin
  Result := (AButton = wmbLeft) and Held;
end;

function TSelectInput.IsButtonJustPressed(AButton: TWarMouseButton): Boolean;
begin
  Result := (AButton = wmbLeft) and Pressed;
end;

function TSelectInput.IsButtonJustReleased(AButton: TWarMouseButton): Boolean;
begin
  Result := (AButton = wmbLeft) and Released;
end;

function TSelectInput.IsKeyHeld(AKey: TWarKey): Boolean;
begin
  Result := (AKey = wkCtrl) and CtrlHeld;
end;

function TSelectInput.IsKeyJustPressed(AKey: TWarKey): Boolean;
begin
  Result := False;
end;

function TSelectInput.IsKeyJustReleased(AKey: TWarKey): Boolean;
begin
  Result := False;
end;

function TSelectInput.GetPositionX: Single;
begin
  Result := X;
end;

function TSelectInput.GetPositionY: Single;
begin
  Result := Y;
end;

end.
