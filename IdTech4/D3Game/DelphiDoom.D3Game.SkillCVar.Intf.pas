{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the cvar of the skill                     }
{                                                                              }
{  Written for this repository (the original reads idCVar globals).            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.SkillCVar.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>The cvar <c>idGameLocal::SetSkill</c> writes</summary>
  ID3SkillCVar = interface
    ['{6F1D0A83-B5E2-47C9-8D14-2A93C7E06B5F}']
    /// <summary>g_skill, as given</summary>
    procedure SetSkillValue(const ASkill: Integer);
  end;

implementation

end.
