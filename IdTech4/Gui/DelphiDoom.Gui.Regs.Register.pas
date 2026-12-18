{******************************************************************************}
{                                                                              }
{  DelphiDoom: gui library - TGuiRegister                                      }
{                                                                              }
{  Port of the GUI of Doom 3 (id Software, GPL v3): ui\RegExp.h, RegExp.cpp    }
{  (idRegister). Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media      }
{  company.                                                                    }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Gui.Regs.Register;

interface

uses
  DelphiDoom.Gui.WinVar.Base, DelphiDoom.Gui.Regs.Types;

type
  /// <summary>
  ///   idRegister: the registers that hold the value of a variable of a window while the expressions
  ///   are evaluated. The variable is not owned (the window owns it).
  /// </summary>
  TGuiRegister = class
  strict private
    FEnabled: Boolean;
    FRegisterType: TGuiRegisterType;
    FName: AnsiString;
    FRegCount: Integer;
    FRegs: array[0..3] of Word;
    FVariable: TGuiWinVar;
    function GetRegs(const AIndex: Integer): Word;
    procedure SetRegs(const AIndex: Integer; const AValue: Word);
    function IsActive: Boolean;
  public
    /// <summary>
    ///   Creates the register of the named variable of that type. It has as many register slots as the type
    ///   has components (<c>GUI_REGISTER_COUNT</c>) and is enabled unless it is a string register.
    /// </summary>
    constructor Create(const AName: AnsiString; const AType: TGuiRegisterType);
    /// <summary>The variable to the registers (nothing if disabled, bound to the state or no longer evaluated)</summary>
    procedure SetToRegs(var ARegisters: TGuiRegisters);
    /// <summary>The registers to the variable (same conditions)</summary>
    procedure GetFromRegs(const ARegisters: TGuiRegisters);
    /// <summary>
    ///   Copies the four register indexes of another register, so that both read the same expressions; the
    ///   variable and the type are not copied.
    /// </summary>
    procedure CopyRegs(const ASource: TGuiRegister);
    /// <summary>
    ///   Whether the register takes part in <c>SetToRegs</c> and <c>GetFromRegs</c>; true by default except
    ///   for a string register. A window disables the register of a variable that a script addresses by name.
    /// </summary>
    property Enabled: Boolean read FEnabled write FEnabled;
    /// <summary>
    ///   The kind of variable the register holds (vec4, rectangle, vec2, vec3, float, int, bool or string);
    ///   it fixes the number of components.
    /// </summary>
    property RegisterType: TGuiRegisterType read FRegisterType;
    /// <summary>The name of the variable, as it was written in the gui file.</summary>
    property Name: AnsiString read FName;
    /// <summary>
    ///   The number of components of the type: 4 for vec4 and rectangle, 3 for vec3, 2 for vec2, 1 for float,
    ///   int and bool, 0 for a string.
    /// </summary>
    property RegCount: Integer read FRegCount;
    /// <summary>
    ///   The index into the register array of the expression for a component, 0 to <c>RegCount</c> - 1.
    /// </summary>
    property Regs[const AIndex: Integer]: Word read GetRegs write SetRegs;
    /// <summary>The variable the register reads and writes; not owned (the window owns it).</summary>
    property Variable: TGuiWinVar read FVariable write FVariable;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec2, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Vec4,
  DelphiDoom.Gui.Rectangle, DelphiDoom.Gui.Window.Types, DelphiDoom.Gui.WinVar.Bool, DelphiDoom.Gui.WinVar.Float,
  DelphiDoom.Gui.WinVar.Int, DelphiDoom.Gui.WinVar.Rectangle, DelphiDoom.Gui.WinVar.Vec2,
  DelphiDoom.Gui.WinVar.Vec3, DelphiDoom.Gui.WinVar.Vec4;

const
  SBadRegisterType = 'idRegister: bad reg type';

constructor TGuiRegister.Create(const AName: AnsiString; const AType: TGuiRegisterType);
begin
  inherited Create;
  FName := AName;
  FRegisterType := AType;
  FRegCount := GUI_REGISTER_COUNT[AType];
  FEnabled := AType <> rtString;
end;

function TGuiRegister.GetRegs(const AIndex: Integer): Word;
begin
  Result := FRegs[AIndex];
end;

procedure TGuiRegister.SetRegs(const AIndex: Integer; const AValue: Word);
begin
  FRegs[AIndex] := AValue;
end;

function TGuiRegister.IsActive: Boolean;
begin
  Result := FEnabled and Assigned(FVariable) and (not Assigned(FVariable.BoundDict)) and FVariable.Eval;
end;

procedure TGuiRegister.SetToRegs(var ARegisters: TGuiRegisters);
var
  LValue: TIdVec4;
  LIndex: Integer;
begin
  if not IsActive then
    Exit;
  LValue.Zero;
  case FRegisterType of
    rtVec4:
      LValue := (FVariable as TGuiWinVec4).Value;
    rtRectangle:
      LValue := (FVariable as TGuiWinRectangle).Value.ToVec4;
    rtVec2:
      begin
        LValue.X := (FVariable as TGuiWinVec2).Value.X;
        LValue.Y := (FVariable as TGuiWinVec2).Value.Y;
      end;
    rtVec3:
      begin
        LValue.X := (FVariable as TGuiWinVec3).Value.X;
        LValue.Y := (FVariable as TGuiWinVec3).Value.Y;
        LValue.Z := (FVariable as TGuiWinVec3).Value.Z;
      end;
    rtFloat:
      LValue.X := (FVariable as TGuiWinFloat).Value;
    rtInt:
      LValue.X := (FVariable as TGuiWinInt).Value;
    rtBool:
      LValue.X := (FVariable as TGuiWinBool).X;
  else
    raise EGuiWindowException.Create(SBadRegisterType);
  end;
  for LIndex := 0 to FRegCount - 1 do
    ARegisters[FRegs[LIndex]] := LValue[LIndex];
end;

procedure TGuiRegister.GetFromRegs(const ARegisters: TGuiRegisters);
var
  LValue: TIdVec4;
  LIndex: Integer;
  LNumber: Single;
begin
  if not IsActive then
    Exit;
  LValue.Zero;
  for LIndex := 0 to FRegCount - 1 do
    LValue[LIndex] := ARegisters[FRegs[LIndex]];
  LNumber := LValue.X;
  case FRegisterType of
    rtVec4:
      (FVariable as TGuiWinVec4).Value := LValue;
    rtRectangle:
      (FVariable as TGuiWinRectangle).Value := TGuiRectangle.FromVec4(LValue);
    rtVec2:
      (FVariable as TGuiWinVec2).Value := LValue.ToVec2;
    rtVec3:
      (FVariable as TGuiWinVec3).Value := LValue.ToVec3;
    rtFloat:
      (FVariable as TGuiWinFloat).Value := LNumber;
    rtInt:
      // an int variable takes the float truncated (a value out of range is $80000000 as cvttss2si gives)
      if (LNumber >= 2147483648.0) or (LNumber < -2147483648.0) or (LNumber <> LNumber) then
        (FVariable as TGuiWinInt).Value := Low(Integer)
      else
        (FVariable as TGuiWinInt).Value := Trunc(LNumber);
    rtBool:
      (FVariable as TGuiWinBool).Value := LNumber <> 0.0;
  else
    raise EGuiWindowException.Create(SBadRegisterType);
  end;
end;

procedure TGuiRegister.CopyRegs(const ASource: TGuiRegister);
var
  LIndex: Integer;
begin
  for LIndex := 0 to 3 do
    FRegs[LIndex] := ASource.FRegs[LIndex];
end;

end.
