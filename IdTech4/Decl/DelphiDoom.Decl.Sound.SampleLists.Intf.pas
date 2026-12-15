{******************************************************************************}
{                                                                              }
{  DelphiDoom: declaration manager - the two sample lists of a sound shader    }
{                                                                              }
{  Not derived from Doom 3 code: written for this repository (GPL v2 or        }
{  later). The lists it describes are numLeadins and numEntries of the         }
{  idSoundShader of Doom 3.                                                    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Decl.Sound.SampleLists.Intf;

{$I DelphiDoom.Decl.inc}

interface

type
  /// <summary>
  ///   How the flat list of <c>IDeclSound.GetSound</c> splits: the lead-ins come first, then the samples. The sound
  ///   world needs the two counts: it plays <c>leadins[choice]</c> when there is one and <c>entries[choice]</c>
  ///   otherwise, with the choice taken among the samples
  /// </summary>
  IDeclSoundSampleLists = interface
    ['{5E0C1A52-7B1E-4C0B-9D4B-4C6E3D0A1123}']
    /// <summary>numLeadins: the first names of <c>GetSound</c></summary>
    function GetNumLeadins: Integer;
    /// <summary>numEntries: the names of <c>GetSound</c> after the lead-ins</summary>
    function GetNumEntries: Integer;
  end;

implementation

end.
