{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - contract between the game of the scenes and the   }
{  maker of the maps                                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.MapAudioAt.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  DelphiDoom.War.Level.Types, DelphiDoom.War.Campaign.Types, DelphiDoom.War.Ui.SceneBase, DelphiDoom.War.MapUi.Types,
  DelphiDoom.War.MapUi.Intf;

type
  /// <summary>
  ///   The sounds that have a place on the map (wa_createAudioWithPosition, wa_createAudioRandomWithPosition): the blows, the
  ///   deaths, the collapses, the chopping, the spells. Apart from IWarMapAudio so that an audio that does not know places
  ///   (a fake) still works: the host then falls back to the sounds with no place
  /// </summary>
  IWarMapAudioAt = interface(IWarMapAudio)
    ['{3B7D4E19-6A82-4C05-9F3E-D1A8C52B0E74}']
    /// <summary>
    ///   The original makes no entity and plays nothing when the fog of war is on and the place is not visible (AAudible
    ///   False); the host says whether the place is audible, because it knows the fog
    /// </summary>
    procedure PlaySoundAt(AAudioId: Integer; AX, AY: Single; AAudible: Boolean);
    /// <summary>
    ///   The sound is drawn before the place is looked at (randomi is an argument of the call in the original), so a sound
    ///   that is not audible still takes its number from the generator
    /// </summary>
    procedure PlayRandomSoundAt(AFromId, AToId: Integer; AX, AY: Single; AAudible: Boolean);
  end;

implementation

end.
