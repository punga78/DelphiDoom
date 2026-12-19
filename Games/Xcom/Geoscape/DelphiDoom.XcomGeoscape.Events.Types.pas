{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - the events of the geoscape that can be  }
{  told without stopping the time (issue 214)                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomGeoscape.Events.Types;

{$I DelphiDoom.XcomGeoscape.inc}

interface

type
  /// <summary>
  ///   The informational popups of the geoscape: the ones that can be told only in the summary. The ones that ask for
  ///   a decision that cannot be taken later (base defense, landing, dogfight, craft without destination, monthly
  ///   report, full stores, autosave) are not here: they always stop the time
  /// </summary>
  TXcomGeoEventKind = (gekUfoDetected, gekUfoLost, gekMissionDetected, gekItemsArriving, gekProduction, gekResearch,
    gekCraftPatrol, gekLowFuel, gekCraftShortage, gekAlienBase);

  /// <summary>One line of the summary</summary>
  TXcomGeoEventEntry = record
    /// <summary>Day, month and time of the game</summary>
    Stamp: string;
    Kind: TXcomGeoEventKind;
    /// <summary>What it is about, with the names of the game; empty when there is nothing to add</summary>
    Detail: string;
  end;

implementation

end.
