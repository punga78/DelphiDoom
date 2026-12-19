{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - what the effects did to the render world   }
{  (contract)                                                                  }
{                                                                              }
{  The counts of the entity definitions of the model and particle actions of   }
{  idEntityFx, for a summary. Written for this repository; licensed under the  }
{  GNU General Public License, version 2 or later.                             }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.FxRenderModelStats.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>What the actions of the effects did to the render world since the game was made (for a summary)</summary>
  ID3FxRenderModelStats = interface
    ['{2F7D8B40-C1E5-4A96-B3D2-58E06A9C1B73}']
    /// <summary>The entity definitions added</summary>
    function GetAdded: Integer;
    /// <summary>The entity definitions updated (the fades)</summary>
    function GetUpdated: Integer;
    /// <summary>The entity definitions freed</summary>
    function GetFreed: Integer;
    /// <summary>The names asked that gave no model (nothing was added for them)</summary>
    function GetMissing: Integer;
  end;

implementation

end.
