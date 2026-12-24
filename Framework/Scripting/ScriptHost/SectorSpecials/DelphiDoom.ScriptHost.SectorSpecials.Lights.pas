{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - the light specials of the scripts                 }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  The Light_* functions of the scripts (PS_Light_* of psi_map.pas).           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.SectorSpecials.Lights;

interface

uses
  DelphiDoom.ScriptHost.SectorSpecials.Base,
  DelphiDoom.ScriptHost.SectorSpecials.Types;

type
  /// <summary>The lights that a script can start</summary>
  TScriptLightSpecials = class(TScriptSectorSpecialsBase)
  strict private
    function Start(const AKind: TScriptLightKind; const ATag, AFirst, ASecond, AThird,
      AFourth: Integer): Boolean;
  public
    /// <summary>
    ///   Sets the light of the sectors tagged ATag to AValue (one byte). True if the engine started something.
    /// </summary>
    function ChangeToValue(const ATag, AValue: Integer): Boolean;
    /// <summary>
    ///   Fades the light of the sectors tagged ATag to AValue over ATics tics. True if the engine started something.
    /// </summary>
    function Fade(const ATag, AValue, ATics: Integer): Boolean;
    /// <summary>
    ///   Makes the sectors tagged ATag flicker between AUpper and ALower. True if the engine started something.
    /// </summary>
    function Flicker(const ATag, AUpper, ALower: Integer): Boolean;
    /// <summary>
    ///   Starts a flash of lightning with 0 tics (Hexen). Always True.
    /// </summary>
    function ForceLightning: Boolean;
    /// <summary>
    ///   Starts a flash of lightning of ATics tics (Hexen). Always True.
    /// </summary>
    function ForceLightningTics(const ATics: Integer): Boolean;
    /// <summary>
    ///   Makes the light of the sectors tagged ATag glow between AUpper and ALower, with the timing given by ATics. True
    ///   if the engine started something.
    /// </summary>
    function Glow(const ATag, AUpper, ALower, ATics: Integer): Boolean;
    /// <summary>
    ///   Lowers the light of the sectors tagged ATag by AValue. True if the engine started something.
    /// </summary>
    function LowerByValue(const ATag, AValue: Integer): Boolean;
    /// <summary>
    ///   Sets the sectors tagged ATag to the highest light of their neighbours. True if the engine started something.
    /// </summary>
    function MaxNeighbor(const ATag: Integer): Boolean;
    /// <summary>
    ///   Sets the sectors tagged ATag to the lowest light of their neighbours. True if the engine started something.
    /// </summary>
    function MinNeighbor(const ATag: Integer): Boolean;
    /// <summary>
    ///   Raise the light of the sectors tagged ATag. See the remarks: AValue has no effect.
    /// </summary>
    /// <remarks>
    ///   The value is not passed to the special (it was never written to the arguments by
    ///   PS_Light_RaiseByValue): the light is raised by 0. The behaviour is kept as it was
    /// </remarks>
    function RaiseByValue(const ATag, AValue: Integer): Boolean;
    /// <summary>
    ///   Makes the sectors tagged ATag strobe between AUpper and ALower, staying AUpperTics and ALowerTics at each. True
    ///   if the engine started something.
    /// </summary>
    function Strobe(const ATag, AUpper, ALower, AUpperTics, ALowerTics: Integer): Boolean;
    /// <summary>
    ///   Doom strobe of the sectors tagged ATag, with the times of the bright and dark phases. True if the engine started
    ///   something.
    /// </summary>
    function StrobeDoom(const ATag, AUpperTics, ALowerTics: Integer): Boolean;
  end;

implementation

{ TScriptLightSpecials }

function TScriptLightSpecials.Start(const AKind: TScriptLightKind; const ATag, AFirst, ASecond,
  AThird, AFourth: Integer): Boolean;
var
  LArguments: TScriptSpecialArguments;
begin
  LArguments := NewArguments;
  SetByte(LArguments, 0, ATag);
  SetByte(LArguments, 1, AFirst);
  SetByte(LArguments, 2, ASecond);
  SetByte(LArguments, 3, AThird);
  SetByte(LArguments, 4, AFourth);
  Result := Specials.SpawnLight(LArguments, AKind);
end;

function TScriptLightSpecials.ChangeToValue(const ATag, AValue: Integer): Boolean;
begin
  Result := Start(slkChangeToValue, ATag, AValue, 0, 0, 0);
end;

function TScriptLightSpecials.Fade(const ATag, AValue, ATics: Integer): Boolean;
begin
  Result := Start(slkFade, ATag, AValue, ATics, 0, 0);
end;

function TScriptLightSpecials.Flicker(const ATag, AUpper, ALower: Integer): Boolean;
begin
  Result := Start(slkFlicker, ATag, AUpper, ALower, 0, 0);
end;

function TScriptLightSpecials.ForceLightning: Boolean;
begin
  Specials.ForceLightning(0);
  Result := True;
end;

function TScriptLightSpecials.ForceLightningTics(const ATics: Integer): Boolean;
begin
  Specials.ForceLightning(ATics);
  Result := True;
end;

function TScriptLightSpecials.Glow(const ATag, AUpper, ALower, ATics: Integer): Boolean;
begin
  Result := Start(slkGlow, ATag, AUpper, ALower, ATics, 0);
end;

function TScriptLightSpecials.LowerByValue(const ATag, AValue: Integer): Boolean;
begin
  Result := Start(slkLowerByValue, ATag, AValue, 0, 0, 0);
end;

function TScriptLightSpecials.MaxNeighbor(const ATag: Integer): Boolean;
begin
  Result := Start(slkMaxNeighbor, ATag, 0, 0, 0, 0);
end;

function TScriptLightSpecials.MinNeighbor(const ATag: Integer): Boolean;
begin
  Result := Start(slkMinNeighbor, ATag, 0, 0, 0, 0);
end;

function TScriptLightSpecials.RaiseByValue(const ATag, AValue: Integer): Boolean;
begin
  Result := Start(slkRaiseByValue, ATag, 0, 0, 0, 0);
end;

function TScriptLightSpecials.Strobe(const ATag, AUpper, ALower, AUpperTics, ALowerTics: Integer): Boolean;
begin
  Result := Start(slkStrobe, ATag, AUpper, ALower, AUpperTics, ALowerTics);
end;

function TScriptLightSpecials.StrobeDoom(const ATag, AUpperTics, ALowerTics: Integer): Boolean;
begin
  Result := Start(slkStrobeDoom, ATag, AUpperTics, ALowerTics, 0, 0);
end;

end.
