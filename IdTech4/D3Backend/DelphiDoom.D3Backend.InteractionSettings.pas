{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the cvars of the interactions as fields        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.InteractionSettings;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.D3Backend.InteractionSettings.Intf;

type
  /// <summary>
  ///   The cvars of the interactions as fields, starting at the defaults of the original: r_skipInteractions,
  ///   r_skipDiffuse, r_skipSpecular, r_skipBump and r_testARBProgram all 0
  /// </summary>
  TD3InteractionSettings = class(TInterfacedObject, ID3InteractionSettings)
  strict private
    FSkipInteractions: Boolean;
    FSkipDiffuse: Boolean;
    FSkipSpecular: Boolean;
    FSkipBump: Boolean;
    FTestArbProgram: Boolean;
  public
    /// <summary>r_skipInteractions</summary>
    function SkipInteractions: Boolean;
    /// <summary>r_skipDiffuse</summary>
    function SkipDiffuse: Boolean;
    /// <summary>r_skipSpecular</summary>
    function SkipSpecular: Boolean;
    /// <summary>r_skipBump</summary>
    function SkipBump: Boolean;
    /// <summary>r_testARBProgram</summary>
    function TestArbProgram: Boolean;
    /// <summary>Sets r_skipInteractions</summary>
    procedure SetSkipInteractions(const AValue: Boolean);
    /// <summary>Sets r_skipDiffuse</summary>
    procedure SetSkipDiffuse(const AValue: Boolean);
    /// <summary>Sets r_skipSpecular</summary>
    procedure SetSkipSpecular(const AValue: Boolean);
    /// <summary>Sets r_skipBump</summary>
    procedure SetSkipBump(const AValue: Boolean);
    /// <summary>Sets r_testARBProgram</summary>
    procedure SetTestArbProgram(const AValue: Boolean);
  end;

implementation

{ TD3InteractionSettings }

function TD3InteractionSettings.SkipInteractions: Boolean;
begin
  Result := FSkipInteractions;
end;

function TD3InteractionSettings.SkipDiffuse: Boolean;
begin
  Result := FSkipDiffuse;
end;

function TD3InteractionSettings.SkipSpecular: Boolean;
begin
  Result := FSkipSpecular;
end;

function TD3InteractionSettings.SkipBump: Boolean;
begin
  Result := FSkipBump;
end;

function TD3InteractionSettings.TestArbProgram: Boolean;
begin
  Result := FTestArbProgram;
end;

procedure TD3InteractionSettings.SetSkipInteractions(const AValue: Boolean);
begin
  FSkipInteractions := AValue;
end;

procedure TD3InteractionSettings.SetSkipDiffuse(const AValue: Boolean);
begin
  FSkipDiffuse := AValue;
end;

procedure TD3InteractionSettings.SetSkipSpecular(const AValue: Boolean);
begin
  FSkipSpecular := AValue;
end;

procedure TD3InteractionSettings.SetSkipBump(const AValue: Boolean);
begin
  FSkipBump := AValue;
end;

procedure TD3InteractionSettings.SetTestArbProgram(const AValue: Boolean);
begin
  FTestArbProgram := AValue;
end;

end.
