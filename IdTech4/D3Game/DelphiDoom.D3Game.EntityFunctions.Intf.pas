{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - script functions called with an entity    }
{                                                                              }
{  Written for this repository from the behavior of idTrigger_Touch of Doom 3  }
{  (Trigger.cpp): the script function of a trigger gets the entity as parameter.}
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.EntityFunctions.Intf;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>
  ///   The global functions of the scripts whose first parameter is an entity, called as idTrigger_Touch::TouchEntities
  ///   calls them: <c>new idThread; CallFunction( entity, func, false ); DelayedStart( 0 )</c>
  /// </summary>
  ID3EntityFunctions = interface
    ['{7A1C5E36-0D42-4B9E-A3F7-28C96B54E1D0}']
    /// <summary>A new thread runs the function at the next service of the scripts; false if there is no function</summary>
    function StartEntityFunction(const AEntityNumber: Integer; const AName: AnsiString): Boolean;
  end;

implementation

end.
