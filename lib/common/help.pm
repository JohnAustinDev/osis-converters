#!/usr/bin/perl
# This file is part of "osis-converters".
#
# Copyright 2021 John Austin (gpl.programs.info@gmail.com)
#
# "osis-converters" is free software: you can redistribute it and/or
# modify it under the terms of the GNU General Public License as
# published by the Free Software Foundation, either version 2 of
# the License, or (at your option) any later version.
#
# "osis-converters" is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with "osis-converters".  If not, see
# <http://www.gnu.org/licenses/>.

# This script might be run on Linux, MS-Windows, or MacOS operating systems.

use strict;

our ($SCRIPT_NAME, @CONV_OSIS, @CONV_PUBS);

# Argument globals
our ($HELP, $INPD, $LOGFILE, $NO_ADDITIONAL, $CONVERSION, $MODRE,
    $SKIPRE, $RAM_GB_EBOOKS_DEF);

our (@VERSE_SYSTEMS, %CF_ADDDICTLINKS, %CONFIG_DEFAULTS,
  @CF_ADDFOOTNOTELINKS, @CF_ADDSCRIPREFLINKS, @CF_FILES, @CF_OSIS2OSIS,
  @CF_SFM2OSIS, @CONFIG_DEPRECATED, @CONFIG_SECTIONS, %CONV_OUTPUT_FILES,
  @CONTINUABLE_CONFIGS, @CONV_OTHER, @OC_CONFIGS, @OC_DEVEL_CONFIGS,
  @OC_LOCALIZABLE_CONFIGS, @OC_SYSTEM_CONFIGS, @OC_SYSTEM_PATH_CONFIGS,
  @OC_URL_CONFIGS, @OSIS_GROUPS, @SWORD_AUTOGEN_CONFIGS, @SWORD_CONFIGS,
  @SWORD_LOCALIZABLE_CONFIGS, @SWORD_NOT_SUPPORTED, @SWORD_OC_CONFIGS,
  @TOC_INSTRUCTIONS, @VSYS_INSTRUCTIONS, %ID_DIRECTIVES, @CONV_PUB_SETS,
  @PROJECT_TYPES, %CF_ADDSCRIPREFLINKSMULTI);

# Each script may take 3 kinds of arguments:
# 'switch' (boolean), 'option' (anything) and 'argument' (file|dir)
# Each argument is specified in %ARG by:
#   [ <global-name>, <default-value>, <short-description>, <documentation> ]
# A short-description of (file|dir) triggers argPath() pre-processing.
# An option whose short-description is enlosed by square brackets has
# an optional value. Optional option values cannot begin with (-|.|/) or
# else they will be interpereted as a separate argument, and its also
# required that 'argument' type arguments remain file|dir, though there
# is still a small ambinguity since argPath() does not require a leading
# './' in file names.
our %ARG = (

  'all' => { # Arguments available to all scripts:

    'option' => {

      'h' => [ 'HELP', undef, '[key]', 'Show '.$SCRIPT_NAME.' synopsis or show help for key and exit. Key can be any control file entry name, control file, or executable name ('.join(', ', @CONV_OTHER, @CONV_OSIS, @CONV_PUBS).').' ],
    },

    'argument' => {

      'first' => [ 'INPD', '.', 'dir', 'Path to an osis-converters project directory. Default is the working directory.' ],

      'second' => [ 'LOGFILE', undef, 'file', 'Log file path. Default is LOG_'.$SCRIPT_NAME.'.txt in the project\'s output directory.' ],
    },
  },

  'convert' => { # Arguments available to only the 'convert' script:

    'switch' => {

      'n' => [ 'NO_ADDITIONAL', 0, 'boolean', 'No additional modules will be run to meet any dependencies.' ],
    },

    'argument' => {

      # this overrides the second argument of 'all' above
      'second' => [ 'LOGFILE', './LOG_convert.txt', 'file', 'Log file path. Default is ./LOG_convert.txt in the working directory.' ],
    },

    'option' => {

      'c' => [ 'CONVERSION', 'sfm2all', 'conv', 'Conversion(s) to run. Default is sfm2all. Others are: ' . join(', ', sort keys %{&getConversionArgs()}) . '.' ],

      'm' => [ 'MODRE', '.+', 'rx', 'Regex matching modules to run. Default is all.' ],

      'x' => [ 'SKIPRE', undef, 'rx', 'Regex matching modules to skip. Default is none.' ],
    },
  },
);

# osis-converters help documentation is stored in the following data structure:
# <script> => [ [ <heading>, [ [ sub-heading|para|list, value(s) ], ... ] ], ... ]
# where: list = [ 'list', [key-heading, description-heading], [ [ <name>, <description> ], ... ] ]
#
# Help strings may include the following special tags:
# HELP(), HELPREF(), PATH(), or [hyperlink](URL)
# See helpTags() for a full description.
our %HELP = (

'convert' => [
  ['SYNOPSIS', [
    ['para', 'With Paratext USFM files in the directory: `/<PROJECT_CODE>/sfm/`
    \b\b `./bin/defaults ./<PROJECT_CODE>`
    \b\b `./bin/convert ./<PROJECT_CODE>`
    \b\b Creates:
    \b* An [OSIS](http://www.crosswire.org/osis/) XML file
    \b* A reference OSIS XML file (if there are USFM reference materials)
    \b* Linked HTML
    \b* epub and azw3 eBook Bibles
    \b* A [SWORD](http://www.crosswire.org/wiki/Main_Page) Bible module
    \b* A SWORD Dictionary module (if there are USFM reference materials)
    \b* [GoBible](http://www.crosswire.org/wiki/Projects:Go_Bible) Java-ME apps' ],

    ['sub-heading', 'USFM / SFM' ],
    ['para', 'Paratext Unified Standard Format Markers (USFM) is the successor of Standard Format Markers (SFM). SFM may require preprocessing before conversion to OSIS (see HELPREF(EVAL_REGEX)).' ],

    ['sub-heading', 'DEFAULT CONTROL FILES' ],
    ['para', 'The conversion process is guided by control files. When the `defaults` program is run on a project, project control files are created from templates located in one of the `defaults` directories. Conversion is controlled by these files located in the project directory. A project is not ready to publish until there are no errors reported in LOG files, warnings have been checked, and all materials and meta-data have been added to the project. For details see HELPREF(defaults)' ],

    ['sub-heading', 'LOG FILES' ],
    ['para', 'Log files report everything about the conversion process. They are written to the module\'s output directory and begin with `LOG_`. Each conversion step generates its own log file containing these labels:' ],
    ['list', ['LABEL', 'DESCRIPTION'], [
      ['ERROR', 'Problems that must be fixed. A solution to the problem is also listed. Fix the first error, because this will often fix following errors.' ],
      ['WARNING', 'Possible problems. Read the message and decide if anything needs to be done.' ],
      ['NOTE', 'Informative notes.' ],
      ['REPORT', 'Conversion reports. Helpful for comparing runs.' ],
    ]],

    ['sub-heading', 'CONVERT' ],
    ['para', 'The `convert` program will schedule and run conversions for one or more projects. It schedules any pre-requisite conversions, insuring each publication is up-to-date. Normally it is the last command run on a project before publication. During development, running individual scripts may be more convenient. The following scripts are called by `convert`, depending on its arguments:' ],
    ['list', ['SCRIPT', 'DESCRIPTION'], &getList([@CONV_OSIS, @CONV_PUBS], [
      ['sfm2osis', 'Convert Paratext SFM/USFM to OSIS XML.' ],
      ['osis2osis', 'Convert an OSIS file from one script to another, or convert control files from one script to another.' ],
      ['osis2ebooks', 'Convert OSIS to eBook publications, including an entire translation eBook publication, sub-publication eBooks and single Bible book eBooks.' ],
      ['osis2html', 'Convert OSIS to HTML, including a table-of-contents and comprehensive navigational links.' ],
      ['osis2sword', 'Convert OSIS to CrossWire SWORD modules. A main module will be produced, as well as a linked dictionary module when applicable.' ],
      ['osis2gobible', 'Convert OSIS to Java-ME feature phone apps.' ],
    ])],

    ['sub-heading', 'SCOPE' ],
    ['para', 'A \'scope\' is a specific way of listing the contents of Bible publications. It is generally a space separated list of OSIS book abbreviations in verse system order (see HELPREF(OSIS_ABBR)). When used in directory names, file names or config.conf entry names, spaces should be replaced by underscores. Example: `Ruth_Esth_Jonah`. Continuous ranges of more than two books are shortened using \'-\'. Example: `Matt-Rev`.' ],

    ['sub-heading', 'SUB-PUBLICATIONS' ],
    ['para', 'A Bible translation may have been published in multiple parts, such as a Penteteuch publication and a Gospels publication. These are referred to as sub-publications. Conversions may output electronic publications for each sub-publication, in addition to the whole. They may also output single Bible book electronic publications. Each electronic publication will include reference materials that fall within its scope.' ],
    ['para', 'A sub-publication is added to a project by putting those SFM files which are part of the sub-publication in subdirectory PATH(MAINMOD/sfm/<scope>) where `<scope>` is the scope of the sub-publication (see HELPREF(scope)). The scope may be prepended with a 2 digit number followed by \'_\' to order the sub-publications within the whole translation.' ],

    ['sub-heading', 'HELP' ],
    ['para', 'Run HELPREF(<setting> | <file> | <script>) to find help on any particular setting, control file or script.'],
  ]],
],

'defaults' => [
  ['SYNOPSIS', [
    ['para', 'Create default control files for a project (for both `MAINMOD` and `DICTMOD` if there is one) from source files located in `defaults` directories. Existing project control files are never changed or overwritten. If a template is located, it will be copied and then modified for the project, otherwise any default file located will be copied. The order of search is:
    \b 1. `<file>_<type>_template.<ext>`
    \b 2. `<file>_template.<ext>`
    \b 3. `<file>_<type>.<ext>`
    \b 4. Any file with the same name and extension.
    \b Where `<file>.<ext>` is `('.join(' | ', grep($_ !~ /^(CF_<vsys>|CF_addDictLinks)/, map($_ =~ /^(.*?)\.[^\.]+$/ ? $1:''), @CF_FILES)).')` and `<type>` is `('.join(' | ', @PROJECT_TYPES, 'dictionary').')` according to the type of project or module.' ],
    ['sub-heading', 'DEFAULTS DIRECTORIES' ],
    ['para', 'All `defaults` files are searched for in the following directories, in order. The first template found is modified and used, otherwise the first file found is used. The directories searched are:
    \b 1. `<project-directory>`
    \b 2. `<project-directory>/../defaults`
    \b 3. `osis-converters/defaults`
    \b NOTE: during #2 each <project-directory> ancestor directory will be searched for a `defaults` directory, not just the parent, so similar projects may be grouped together in subdirectories, sharing default files.' ],
  ]],
],

'sfm2osis' => [

  ['SYNOPSIS', [
    ['sub-heading', 'CONVERT PARATEXT FILES INTO OSIS XML' ],
    ['para', 'OSIS is an xml standard for encoding Bibles and related texts (see: [](http://crosswire.org/osis/)). The OSIS files generated by sfm2osis include meta-data, explicit references, cross-references and textual information not present in the original Paratext USFM/SFM source files. The resulting OSIS file is a more complete source file than the original Paratext files and is an excellent intermediate format, easily and reliably converted into any other format.' ],

    ['para', 'A project conversion creates a main OSIS file, which may contain a Bible, Children\'s Bible or commentary. Related Paratext glossaries, maps and other reference materials, if they exist, are all included in another OSIS file. These two OSIS files are converted as separate modules, referred to as MAINMOD and DICTMOD. If a project has a DICTMOD, it will appear as a subdirectory of the main module, ending with `DICT`.' ],

    ['para', 'The SFM to OSIS conversion process is directed by the following control files:' ],
    ['list', ['FILE', 'DESCRIPTION'], &getList(\@CF_FILES, [
      ['config.conf', 'Configuration file with settings and meta-data for a project.' ],
      ['CF_sfm2osis.txt', 'Place and order converted SFM files within the OSIS file and record deviations from the standard markup and verse system.' ],
      ['CF_<vsys>.xml', 'Insert Bible cross-references into the text.' ],
      ['CF_addScripRefLinks.txt', 'Control parsing of scripture references from the text and their conversion to working OSIS hyperlinks.' ],
      ['CF_addDictLinks.xml', 'Control parsing of reference material references from the text and their conversion to working OSIS hyperlinks.' ],
      ['CF_addFootnoteLinks.txt', 'Control parsing of footnote references from the text and their conversion to working OSIS hyperlinks.' ],
    ])],
    ['para', 'Default control files are created by the \'defaults\' command. For help on an individual file or command run: HELPREF(<file> | <command>)' ],

    ['sub-heading', 'TABLE OF CONTENTS'],
    ['para', 'A table of contents or menu system (referred to as the TOC) is a critical part of most electronic publications. Bible books, chapters, introductions, glossaries, tables, maps and other reference materials appear in the TOC. The sfm2osis script tries to auto-detect TOC entries, and marks them. But the TOC is also customizable. By default, USFM `\toc2` tags create new TOC entries. Alternative `\tocN` tags may be used if desired (see HELPREF(TOC)). Chapters and glossary keywords automatically appear in the TOC and do not need a `\tocN` tag. Note: `EVAL_REGEX` may be used to insert a TOC tag into an SFM file.' ],
    ['para', 'Two renderings of the TOC are generated. One is a detached, hierarchical TOC having up to three levels of hierarchy. This fits the requirements of an eBook TOC. The second is an inline TOC appearing along with the text in segments, having no hierarchical limitations. This fits the requirments of SWORD. Some ePublications use both renderings, such as epub. '],
    ['para', 'One or more of the following instructions may be prepended to any TOC title to fine tune how the TOC is rendered:' ],
    ['list', ['INSTRUCTION', 'DESCRIPTION'], &getList(\@TOC_INSTRUCTIONS, [
      ['[levelN]', 'Explicitly specifies the TOC hierarchy level. Where `N` is 1 for top level, 2 for second, or 3 for inner-most level. By Default, TOC hierarchy level is determined from OSIS element hierarchy.' ],
      ['[parent]', 'Force a TOC to become a parent by making the following TOC\'s to have the next highest TOC level.' ],
      ['[not_parent]', 'Force the children of a TOC entry to follow the parent by inheriting its TOC level.' ],
      ['[no_toc]', 'Prevents a chapter, keyword, or TOC milestone from creating an entry in the TOC. Also see `[inline_toc_last]`.' ],
      ['[no_inline_toc]', 'Remove a TOC entry from the inline TOC child-link-menu. This could result in broken link errors for non-eBook publications.' ],
      ['[only_inline_toc]', 'Remove a TOC entry from the detached TOC.' ],
      ['[no_main_inline_toc]', 'Remove a TOC entry from the main inline TOC link-menu. The main inline TOC link-menu appears at the beginning of an ePublication and serves as the overall inline TOC for the entire publication. The TOC entry may still appear in subsequent inline TOC child-link-menus.' ],
      ['[inline_toc_first]', 'Place the inline TOC child-link-menu at the top of the chapter. This only applies to non-glossary DICTMOD chapters, where by default inline TOC child-link-menus are placed at the end of the chapter.' ],
      ['[inline_toc_last]', 'Place the inline TOC child-link-menu at the end of the chapter. This only applies to MAINMOD, where by default inline TOC child-link-menus are placed at the beginning of the chapter. OPTIONAL: When an inline TOC child-link-menu is going to be placed at the end of a chapter, a TOC entry marked as `[no_toc]` may be added to the chapter to signify the location where the child-link-menu should be placed, rather than at the end.' ],
      ['[bookSubGroup]', 'The TOC entry corresponds to a Bible book sub-group introduction; useful for distinguishing it from the main book-group introduction.' ],
    ])],

    ['sub-heading', 'SFM ID DIRECTIVES' ],
    ['para', 'All USFM files begin with an \id tag. Special directives may be appended to the \id tag to mark its content for special purposes or to place content appropriately within the OSIS file. Although SFM files are converted and appended to the OSIS file in the order they are `RUN` in `CF_sfm2osis.txt`, an SFM file\'s content may need to appear in different locations. For instance an SFM file may contain a `\periph` tag for the copyright information, another for the introduction and another for end-notes. Each should take a different location within the OSIS file even though they reside together in the same SFM file. ID directives will handle this situation and more.' ],
    ['para', 'Each ID directive has the form `<directive> == <value>` and will act on one or more OSIS div elements. A set of ID directives may be appended to an `\id` tag, with each directive separated by a comma, and all must appear on a single line. ID directives are not part of the original SFM source file. The default `CF_sfm2osis.txt` file uses `EVAL_REGEX` to append default directives to the `\id` tag. There are two types of ID directive:' ],
    ['list', ['', ''], [
      ['(P)', 'Placement directives select the OSIS div element referred to on the left of the `==` and mark, move or remove it according to the right side\'s xpath expression or keyword. An xpath expression selects one or more OSIS XML nodes, before which the div element will be placed. The `remove` keyword removes the div element entirely from the OSIS file. The `mark` keyword leaves the div where it is. If not removed, the div element will be marked by all previous marking ID directives in the set. If the xpath expression selects more than one node, the marked div element will be copied and placed before each selected node. Example placement directives:
      \b`"Table of Contents" == remove`,
      \b`introduction == osis:div[@osisID="Gen"]/node()[1]`' ],
      ['(M)', 'Mark directives will mark OSIS div elements in some way. The kind of mark left of `==` having the value to the right, will be applied to each OSIS div element selected by subsequent placement directives in the set. Example marking directives:
      \b`cover == yes`,
      \b`scope == Matt-Rev`
      \bWhen the `\id` line has been fully processed, the top OSIS div element will be marked if it was not explicitly marked by the `location == mark` directive. Any particular mark will cease for that set after a `<mark-type> == stop` directive.' ],
    ]],
    ['list', ['DIRECTIVE', 'DESCRIPTION'], &addDirectiveType(&getList( [map(@{$ID_DIRECTIVES{$_}}, reverse sort keys %ID_DIRECTIVES)], [
      ['location', ' Selects the OSIS div of the converted SFM file for marking or placement. When an SFM file contains `\periph` sections which are also being placed, those `\periph` sections are removed from their position within the parent OSIS div. Therefore when the entire contents of an SFM file is placed somewhere else, `location == remove` may be used to remove the resulting empty parent div element from the OSIS file.' ],
      ['<identifier>', 'Selects an OSIS child div of the converted SFM file for marking or placement. The identifier must be an OSIS div type, OSIS div subType, USFM periph type, or USFM periph name. A USFM periph name must be enclosed in double quotes. The next div child matching the identifier will be selected. Note: An SFM file\'s top (parent) div should be selected using `location`.' ],
      ['x-unknown', 'Selects the next OSIS child div of the converted SFM file, regardless of what it is.' ],
      ['scope', 'Marks OSIS div elements with a given scope. This may be used to mark the Pentateuch introduction with `scope == Gen-Deut` for instance, associating it with each of book of the Pentateuch.' ],
      ['subType', 'Marks OSIS div elements with a subType name attribute. Mainly this attribute just facilitates grouping of entries in the default CF_addDictLinks.xml files that are created during the sfm2osis conversion. The subType value must match `x-([^\s])+` for the OSIS to validate.' ],
      ['feature', 'Mark OSIS div elements for use with a particular feature. See SPECIAL FEATURES below.' ],
      ['cover', 'Takes a `( yes | no )` value. A value of yes marks OSIS div elements to receive a cover image when scope matches an available cover image. Use in conjunction with the scope ID directive.' ],
      ['conversion', 'Takes a space separated list of conversions for which the marked OSIS div is to be included. For conversions not listed, the OSIS div will be removed. Conversion options are `( ' . join(' | ', 'none', &PUB_TYPES(), @CONV_PUB_SETS) . ')`.' ],
      ['not_conversion', 'Takes a space separated list of conversions during which the marked OSIS div is to be removed. Conversion options are `( ' . join(' | ', &PUB_TYPES(), 'CF_addDictLinks', 'CF_addDictLinks.bible', 'CF_addDictLinks.dict', @CONV_PUB_SETS) . ')`.' ],
    ]))],

    ['sub-heading', 'SPECIAL FEATURES' ],
    ['para', 'The directive `feature == <feature>` may be used to mark OSIS div elements for special purposes (see HELPREF(SFM ID DIRECTIVES)). Supported features are:' ],
    ['list', ['FEATURE', 'DESCRIPTION'], [
      ['NO_TOC', 'A glossary marked with this feature will not appear in any table of contents or navigational menus. This is useful on material that was duplicated as a glossary containing targets for textual links.' ],
      ['INT', 'When a translation has introductory material that applies to the whole, it is useful to have this material added to navigation menus. It will then be accessible from every introduction, chapter and keyword, rather than from one location alone. To enable this feature, include a `RUN` statement for the introduction SFM file in both `MAINMOD/CF_sfm2osis.txt` and  `DICTMOD/CF_sfm2osis.txt` adding the `feature == INT` ID directive each time. The other requirement is the use of EVAL_REGEX to convert headings into keywords in DICTMOD. Here is an example:
      \b
      \b`/MAINMOD/CF_sfm2osis.txt` might contain:
      \b`EVAL_REGEX:s/(\\\\id [^\\n]+)/$1, feature == INT/`
      \b`RUN:../sfm/FRT.SFM`
      \b
      \b`/DICTMOD/CF_sfm2osis.txt` might contain:
      \b`EVAL_REGEX:s/(\\\\id [^\\n]+)/\\\\id GLO feature == INT/`
      \b`EVAL_REGEX:s/^\\\\(?:imt|is) (.*?)$/\\\\m \\\\k $1\\\\k*/gm`
      \b`RUN:../sfm/FRT.SFM`' ],
      ['NAVMENU', 'Navigation menus are created automatically from the TOC. But when custom navigation menus are desired, the NAVMENU feature may be used. Design the custom menu in USFM and append the ID directive to its `\id` tag:
      \b`feature == NAVMENU.<osisID>.<replace|top>`
      \bUsing the osisID of an existing navigation menu to modify, and using either `replace` to replace that menu, or `top` to insert the custom menu at the top of that menu.' ],
    ]],

    ['sub-heading', 'HOOKS' ],
    ['para', 'For situations when custom processing is required, hooks are provided for custom Perl scripts and XSLT transforms. Use hooks only when EVAL_REGEX is insufficient as they complicate project maintenance. Perl scripts have two arguments: input OSIS file and output OSIS file, while XSLT transforms use standard XML output.' ],
    ['para', 'Scripts with these names in a module directory will be called at different points during the conversion to OSIS:' ],
    ['list', ['HOOK', 'WHEN CALLED'], [
      ['bootstrap.pl', 'The sfm2osis or osis2osis script will execute it before conversion begins. It must appear in a project\'s top directory, and it takes no arguments. It may be used to copy or process any project file etc., but should be used only when osis2osis is insufficient (see HELPREF(osis2osis)).' ],
      ['preprocess.pl', 'It will be executed after usfm2osis.py does the initial conversion to OSIS, before subsequent processing. Use EVAL_REGEX when preprocessing of SFM files would be sufficient.' ],
      ['preprocess.xsl', 'Same as preprocess.pl (after it).' ],
      ['postprocess.pl', 'It will be executed after an OSIS file has been fully processed, but before OSIS validation and final checks.' ],
      ['postprocess.xsl', 'Same as postprocess.pl (after it).' ],
    ]],

  ]],

  ['config.conf', [
    ['para', 'Each project has a `config.conf` file. The configuration file contains conversion settings and meta-data for the project. A project consist of a single main module, and possibly a single dictionary module containing reference material. The `config.conf` file may have multiple sections. The main section contains configuration settings applying to the entire project, while settings in other sections are effective in their particular context, overriding any matching settings of the main section. The \'system\' section is different as it contains global constants that are the same in any context. The following sections are recognized: '.join(', ', map("`$_`", @CONFIG_SECTIONS)). ' (where `MAINMOD` is the project code and `DICTMOD` is the project code suffixed with `DICT`).' ],
    ['para', 'The following table lists the available entries of `config.conf`. See the end of the table for the meaning of letters in parenthesis which follow some entry names.'],
    ['list', ['ENTRY', 'DESCRIPTION'], &addConfigType(&getList(&configList(), [
      [ 'Abbreviation', 'A short localized name for the module.' ],
      [ 'About', 'Localized information about the module. Similar to `Description` but longer.' ],
      [ 'Description', 'A short localized description of the module.' ],
      [ 'KeySort', 'This entry enables localized list sorting by character collation. Square brackets are used to separate any arbitrary case sensitive regular expressions which are to be treated as single characters during the sort comparison. Also, a single set of curly brackets can be used around a regular expression which matches any characters/patterns that need to be ignored during the sort comparison. IMPORTANT: Any square or curly bracket within regular expressions must have an additional backslash before it. NOTE: The regular expression processor currently in use does not support look-around assertions.' ],
      [ 'AudioCode', 'A publication code for associated audio. Multiple modules having different scripts may reference the same audio.' ],
      [ 'AddScripRefLinks', 'Select whether to parse scripture references in the text and convert them to hyperlinks: `(true | false | AUTO)`. `AUTO` runs the parser only if `CF_addScripRefLinks.txt` is present for the module.' ],
      [ 'AddDictLinks' => 'Select whether to parse glossary references in the text and convert them to hyperlinks: `(true | false | check | AUTO)`. `AUTO` runs the parser only if `CF_addDictLinks.txt` is present for the module.' ],
      [ 'AddFootnoteLinks' => 'Select whether to parse footnote references in the text and convert them to hyperlinks: `(true | false | AUTO)`. `AUTO` runs the parser only if `CF_addFootnoteLinks.txt` is present for the module.' ],
      [ 'AddCrossRefLinks' => 'Select whether to insert externally generated cross-reference notes into the text: `(true | false |AUTO)`. `AUTO` adds them only if a `CF_<vsys>.xml` file is found for the project (see HELPREF(Adding External Cross-References)).' ],
      [ 'Versification' => 'The versification system of the project. All deviations from this verse system must be recorded in CF_sfm2osis.txt by VSYS instructions. Supported options are: '.join(', ', map("`$_`", @VERSE_SYSTEMS)).'.' ],
      [ 'TOC' => 'A number from 1 to 3 indicating which SFM tag to use for generating the table of contents: `\toc1`, `\toc2` or `\toc3`.' ],
      [ 'TitleCase' => 'A number from 0 to 3 selecting letter casing for table of contents titles: 0 is as-is, 1 is Like This, 2 is LIKE THIS, 3 is Like this.' ],
      [ 'TitleTOC' => 'A number from 1 to 3 indicating which Bible book title to use for the TOC and single book publications: 1 uses the BookNames.xml `long` name or the book `\toc1` tag, 2 uses the BookNames.xml `short` name or the book `\toc2` tag, and 3 uses the BookNames.xml `abbr` name or book `\toc3` tag.' ],
      [ 'MakeSet[comp]' => 'When there are sub-publications, this selects whether to create a single ePublication containing everything in the OSIS file: `(true | false | AUTO)`.'],
      [ 'MakeSet[full]' => 'Select whether or which ePublications to create for individual sub-publications within the OSIS file: `(true | false | AUTO | <scope> | first | last)`.' ],
      [ 'MakeSet[book]' => 'Select whether or which ePublications to create for individual Bible books within the OSIS file: `(true | false | AUTO | <OSIS-book> | first | last)`.' ],
      [ 'MakeTypes' => 'Select which type, or types, of publications to make: `(AUTO | '.join(' | ', &CONV_OUTPUT_FILES('osis2ebooks')).')`.' ],
      [ 'CombineGlossaries' => 'Set to `true` to combine all glossaries into one, or false to keep them separate. `AUTO` lets osis-converters decide.' ],
      [ 'FullResourceURL' => 'Single Bible book eBooks often have links to other books. This URL is where the full publication may be found.' ],
      [ 'CustomBookOrder' => 'Set to `true` to allow Bible book order to remain as it appears in CF_sfm2osis.txt, rather than project versification order: `(true | false)`.' ],
      [ 'ReorderGlossaryEntries' => 'Set to `true` and all glossaries will have their entries re-ordered according to KeySort, or else set to a regex to re-order only glossaries whose titles match: `(true | <regex>)`.' ],
      [ 'CombinedGlossaryTitle' => 'A localized title for the combined glossary in the Table of Contents.' ],
      [ 'BookGroupTitle\[\w+\]' => 'A localized title to use for one the book groups. `BookGroupTitle[NT]` is the New Testament\'s title and `BookGroupTitle[OT]` is the Old Testament\'s title. One of the following book group codes must appear between the square brackets: `'.join(', ', @OSIS_GROUPS).'`. Example: `BookGroup[NT]=The New Testament` or `BookGroup[Apocrypha]=The Apocrypha`' ],
      [ 'TranslationTitle' => 'A localized title for the entire translation.' ],
      [ 'IntroductionTitle' => 'A localized title for Bible book introductions.' ],
      [ 'SubPublicationTitle\[\S+\]', 'The localized title of a particular sub-publication. The scope of the sub-publication must appear between the square brackets (see HELPREF(SUB-PUBLICATIONS) and see HELPREF(scope)).' ],
      [ 'NormalizeUnicode' => 'Apply a Unicode normalization to all characters: `(true | false | NFD | NFC | NFKD | NFKC | FCD)`.' ],
      [ 'Lang' => 'ISO language code and script code. Examples: tkm-Cyrl or tkm-Latn' ],
      [ 'ARG_\w+' => 'Config settings for undocumented fine control.' ],
      [ 'GlossaryNavmenuLink\[[1-9]\]' => 'Specify a custom main navigation menu link. For example to change the title of the second link on the main menu: `GlossaryNavmenuLink[2]=New Title` or to bypass a sub-menu having only one link on it: `GlossaryNavmenuLink[1]=&osisRef=<osisID>&text=My Link Title`' ],
      [ 'History_[\d\.]+' => 'Each version of released publications should have one of these entries describing what was new in that version.' ],
      [ 'Version', 'The version of the publication being produced. There should be a corresponding `History_<version>` entry stating what is new in this version.' ],
      [ 'COVERS', 'Location where cover images may be found. Cover images should be named: `<project-code>_<scope>.jpg` and will then automatically be included in the appropriate OSIS files.' ],
      [ 'Copyright', 'Contains the copyright notice for the work, including the year of copyright and the owner of the copyright.' ],
      [ 'CopyrightContactAddress', 'Address of the copyright holder.' ],
      [ 'CopyrightContactEmail', 'Email address of the copyright holder.' ],
      [ 'CopyrightContactNotes', 'Notes concerning copyright holder contact.' ],
      [ 'CopyrightContactName', 'Name for copyright contact.' ],
      [ 'CopyrightDate', 'Four digit copyright year.' ],
      [ 'CopyrightHolder', 'Name of the copyright holder.' ],
      [ 'CopyrightNotes', 'Notes from the copyright holder.' ],
      [ 'DEBUG', 'Set to `true` enable debugging log output.' ],
      [ 'Direction', 'LtoR (Left to Right), RtoL (Right to Left) or BiDi (Bidirectional)' ],
      [ 'DistributionLicense', 'see: [](https://wiki.crosswire.org/DevTools:conf_Files)' ],
      [ 'DistributionNotes', 'Additional distribution notes.' ],
      [ 'EBOOKS', 'Location where eBooks are published.' ],
      [ 'FONTS', 'Permanent location where specified fonts can be found.' ],
      [ 'Font', 'The font to use for electronic publications.' ],
      [ 'NO_FORKS', 'Set to `true` to disable the multi-thread fork feature. Doing so may increase conversion time.' ],
      [ 'OUTDIR', 'Location where output files should be written. OSIS, LOG and publication files will appear in a module subdirectory here. Default is an `output` subdirectory within the module.' ],
      [ 'Obsoletes', 'see: [](https://wiki.crosswire.org/DevTools:conf_Files)' ],
      [ 'REPOSITORY', 'Location where SWORD modules are published.' ],
      [ 'ShortCopyright', 'Short copyright string.' ],
      [ 'ShortPromo', 'A link to the home page for the module, perhaps with an encouragement to visit the site.' ],
      [ 'TextSource', 'Indicates a name or URL for the source of the text.' ],
      [ 'VAGRANT', 'Set to `true` to force osis-converters to run in a Vagrant VirtualBox virtual machine.' ],
      [ 'PreferredCSSXHTML', 'SWORD module css may be included by placing it in a `module.css` file located in a default directory (See HELPREF(defaults)).' ],
      [ 'ProjectType', 'Type of project. Options are: `' . join(' | ', @PROJECT_TYPES) . '`.' ],
      [ 'RAM_GB_EBOOKS', 'The required amount of RAM that needs to be free before the scheduler will start another eBook or HTML build. The value must either be a number (as GB) or a percent of the total RAM. Default is '.$RAM_GB_EBOOKS_DEF.'. Increase this value if scheduled eBook builds are using too much RAM.' ],
    ], 1))],
    ['list', ['' ,''],
    [
      ['(C)', 'Continuable from one line to another using a backslash character.'],
      ['(L)', 'Localizable by appending underscore and language ISO code to the entry name.'],
      ['(P)', 'Path of a local file or directory.' ],
      ['(S)', 'May appear in the system section only.'],
      ['(U)', 'An http or https URL.' ],
      ['(W)', 'SWORD standard (see: [](https://wiki.crosswire.org/DevTools:conf_Files)).'],
    ]],
  ]],

  ['CF_sfm2osis.txt', [
    ['para', 'This control file is required for sfm2osis conversions. It should be located in each module\'s directory (both MAINMOD and DICTMOD if there is one). It controls what material appears in each module\'s OSIS file and in what order, and is used to apply Perl regular expressions for making changes to SFM files before conversion. ' ],
    ['list', ['COMMAND', 'DESCRIPTION'], &getList([@CF_SFM2OSIS], [
      ['EVAL_REGEX', 'Any perl regular expression to be applied to source SFM files before conversion. An EVAL_REGEX instruction is only effective for the RUN statements which come after it. The EVAL_REGEX command may be suffixed with a label or path in parenthesis and must be followed by a colon. A label might make organizing various kinds of changes easier, while a file path makes the EVAL_REGEX effective on only a single file. If an EVAL_REGEX has no regular expression, all previous EVAL_REGEX commands sharing the same label are canceled.
      \bExamples:
      \b`EVAL_REGEX: s/^search/replace/gm`
      \b`EVAL_REGEX(myfix): s/^search/replace/gm`
      \b`EVAL_REGEX(./sfm/file/path.sfm): s/^search/replace/gm`' ],
      ['RUN', 'Causes an SFM file to be converted and appended to the module\'s OSIS file. Each RUN must be followed by a colon and the file path of an SFM file to convert. RUN can be used more than once on the same file. IMPORTANT: Bible books are normally re-ordered according to the project\'s versification system. To maintain RUN Bible book order, `CustomBookOrder` must be set to true in `config.conf`.' ],
      ['SPECIAL_CAPITALS', 'Was used to enforce non-standard capitalizations. It should only be used if absolutely necessary, since Perl Unicode is now good at doing the right thing on its own. It is better to use EVAL_REGEX to replace offending characters with the proper Unicode character.' ],
      ['PUNC_AS_LETTER', 'Was used to treat a punctuation character as a letter for pattern matches. It is far better to use `EVAL_REGEX` to replace a punctuation character with the proper Unicode character, which will automatically be treated properly.' ],
    ])],
    ['sub-heading', 'VSYS INSTRUCTIONS' ],
    ['para', 'The other purpose of the `CF_sfm2osis.txt` file for Bibles and commentaries is to describe deviations from the versification standard. These deviations should be recorded so references from external documents may be properly resolved, and parallel rendering with other texts can be done. Each verse is identified according to the project\'s strictly defined versification. The commands to accomplish this begin with VSYS. Their proper use results in OSIS files containing both a rendering of the translator\'s custom versification and a rendering of the standard versification. OSIS files can then be rendered in either scheme using the corresponding XSLT stylesheet. ' ],
    ['para', 'VSYS instructions are evaluated in verse system order regardless of their order in the control file. A verse may be affected by multiple VSYS instructions. VSYS operations on entire chapters are not supported except for VSYS_EXTRA chapters at the end of a book (such as Psalm 151 of Synodal).'],
    ['list', ['COMMAND', 'DESCRIPTION'], &getList([@VSYS_INSTRUCTIONS], [
      ['VSYS_MISSING', 'Specifies that this translation does not include a range of verses of the standard versification scheme. This instruction takes the form:
      \b`VSYS_MISSING: Josh.24.34.36`
      \bMeaning that Joshua 24:34-36 of the standard versification scheme has not been included in the custom scheme. When the OSIS file is rendered as the standard versification scheme, the preceeding verse\'s osisID will be modified to include the missing range. But any externally supplied cross-references that refer to the missing verses will be removed. If there are verses in the chapter having the verse numbers of the missing verses, then the standard versification rendering will renumber them and any following verses upward by the number of missing verses, and alternate verse numbers will be appended to display the original verse numbers. References to affected verses will be tagged so as to render them correctly in either standard or custom versification schemes. An entire missing chapter is not supported unless it is the last chapter in the book.' ],
      ['VSYS_EXTRA', 'Used when translators inserted a range of verses that are not part of the project\'s versification scheme. This instruction takes the form:
      \b`VSYS_EXTRA: Prov.18.8 <- Synodal:Prov.18.8`
      \b The left side is a verse range specifying the extra verses in the custom verse scheme, and the right side range is a universal address for those extra verses. The universal address is used to record where the extra verses originated from. When the OSIS file is rendered in the standard versification scheme, the additional verses will become alternate verses appended to the preceding verse, and if there are verses following the extra verses, they will be renumbered downward by the number of extra verses, and alternate verse numbers will be appended displaying the custom verse numbers. References to affected verses will be tagged so as to render correctly in either the standard or custom versification scheme. The extra verse range may be an entire chapter if it occurs at the end of a book (such as Psalm 151). When rendered in the standard versification scheme, an alternate chapter number will then be inserted and the entire extra chapter will be appended to the last verse of the previous chapter.' ],
      ['VSYS_FROM_TO', 'This is usually not the right instruction to use; it is used internally as part of other instructions. It does not affect any verse or alternate verse markup. It could be used if a verse is marked in the text but is left empty, while there is a footnote about it in the previous verse (but see `VSYS_MISSING_FN` which is the more common case). '],
      ['VSYS_EMPTY', 'Like `VSYS_MISSING`, but is only to be used if regular empty verse markers are included in the text. This instruction will only remove external scripture cross-references to the removed verses.' ],
      ['VSYS_MOVED', 'Used when translators moved a range of verses from the expected location within the project\'s versification scheme to another location. This instruction can have several forms:
      \b`VSYS_MOVED: Rom.14.24.26 -> Rom.16.25.27`
      \b Indicates the range of verses given on the left was moved from its expected location to a custom location given on the right. Rom.16.25.27 is Romans 16:25-27. Both ranges must cover the same number of verses. Either or both ranges may end with the keyword `PART` in place of the range\'s last verse, indicating only part of the verse was moved. References to affected verses will be tagged so as to render correctly in both standard and custom versification schemes. When verses are moved within the same book, the verses will be fit into the standard verse scheme. When verses are moved from one book to another, the effected verses will be recorded in both places within the OSIS file, and depending on how the OSIS file is rendered, the verses will appear in one location or the other.
      \b`VSYS_MOVED: Tob -> Apocrypha[Tob]`
      \b Indicates the entire book on the left was moved from its expected location to a custom book-group[book] given on the right. See HELPREF(OSIS_GROUPS) for supported book-groups and HELPREF(OSIS_ABBR_ALL) for supported books. An index number may be used on the right side in place of the book name. The book will be recorded in both places within the OSIS file, and depending on how the OSIS file is rendered, the book will appear in one location or the other.
      \b`VSYS_MOVED: Apocrypha -> bookGroup[2]`
      \bIndicates the entire book-group on the left was moved from its expected location to a custom book-group index on the right. See HELPREF(OSIS_GROUPS) for supported book-groups. The book-group will be recorded in both places within the OSIS file, and depending on how the OSIS file is rendered, the book-group will appear in one location or the other.' ],
      ['VSYS_MOVED_ALT', 'Like `VSYS_MOVED` but this should be used when alternate verse markup like `\va 2\va*` has been used by the translators for the verse numbers of the moved verses (rather than regular verse markers which is the more common case). If both regular verse markers (showing the source system verse number) and alternate verse numbers (showing the fixed system verse numbers) have been used, then `VSYS_MOVED` should be used. This instruction will not change the OSIS markup of alternate verses. '],
      ['VSYS_MISSING_FN', 'Like `VSYS_MISSING` but is only to be used if a footnote was included in the verse before the missing verses which gives the reason for the verses being missing. This instruction will simply link the verse having the footnote together with the missing verse.' ],
      ['VSYS_CHAPTER_SPLIT_AT', 'Used when the translators split a chapter of the project\'s versification scheme into two chapters. This instruction takes the form:
      \b`VSYS_CHAPTER_SPLIT_AT: Joel.2.28`
      \b When the OSIS file is rendered as the standard versification scheme, verses from the split onward will be appended to the end of the previous verse and given alternate chapter:verse designations. Verses of any following chapters will also be given alternate chapter:verse designations. References to affected verses will be tagged so as to be correct in both the standard and the custom versification scheme.' ],
    ])],
  ]],

  ['CF_vsys.xml', [
    ['sub-heading', 'ADDING EXTERNAL CROSS-REFERENCES' ],
    ['para', 'A strictly defined address is assigned to each verse, making it is possible to incorporate a list of cross-references into the translation. These cross-references, although not part of the original translation, can be an excellent Bible study tool. The cross-reference list must belong to the same versification system as the project. The list must be placed in PATH(AddCrossRefs/CF_<vsys>.xml) within a `defaults` directory (see HELPREF(defaults)). `<vsys>` is the project\'s versification system (options are: '.join(', ', map("`$_`", @VERSE_SYSTEMS)).'). These verse systems are defined in `canon_<vsys>.h` of [SWORD](https://crosswire.org/svn/sword/trunk/include/). Verse maps between these verse systems are defined in `<vsys>.properties` of [JSWORD](https://github.com/crosswire/jsword/tree/master/src/main/resources/org/crosswire/jsword/versification)'],
    ['para', 'Cross-references in the list are localized and inserted into the appropriate verses as OSIS notes. Two note types are supported: parallel-passage, and cross-reference. Parallel-passage references are inserted at the beginning of a verse, and cross-references at the end.' ],
    ['para', 'The `CF_<vsys>.xml` file is an OSIS file with books, chapters and verses following the versification system; the only content required however are OSIS notes. Example OSIS notes:
    \b`<note type="crossReference" osisRef="Gen.1.1" osisID="Gen.1.1!crossReference.r1">`
    \b`<reference osisRef="Josh.14.15"/>`
    \b`<reference osisRef="Judg.1.10"/>`
    \b`<reference osisRef="Gen.13.18"/>`
    \b`<reference osisRef="Gen.23.2"/>`
    \b`</note>`
    \b`<note type="crossReference" subType="x-parallel-passage" osisRef="Gen.1.1" osisID="Gen.1.1!crossReference.p1">`
    \b`<reference osisRef="1Chr.1.35-1Chr.1.37" type="parallel"/>`
    \b`</note>`'],
  ]],

  ['CF_addScripRefLinks.txt', [
    ['para', 'Paratext publications typically contain localized scripture references found in cross-reference notes, footnotes, introductions and other reference material. These references are an invaluable study aid. However, they often are unable to function as hyperlinks until converted from localized textual references to standardized universal references. This control file tells the parser how to search the text for textual scripture references, and how to translate them into standardized hyperlinks.' ],
    ['para', 'Descriptions below may refer to extended references. An extended reference is a series of individual scripture references which together form a single sentence. An example of an extended reference is: See also Gen 4:4-6, verses 10-14 and chapter 6. The parser searches the text for extended references, and then parses each reference individually, in order, remembering the book and chapter context of the previous reference.' ],
    ['para', '(multi): These settings may be used multiple times in the control file. All other settings may only be used once, otherwise only the last instance will be effective.' ],
    ['list', ['SETTING', 'DESCRIPTION'], &addMultiType(&getList([@CF_ADDSCRIPREFLINKS], [
      ['CONTEXT_BOOK', 'Textual references do not always include the book being referred to. Then the target book must be discovered from the context of the reference. Where the automated context search fails to discover the correct book, the `CONTEXT_BOOK` setting should be used. It takes the following form:
      \b`CONTEXT_BOOK: Gen if-xpath ancestor::osis:div[1]`
      \bWhere `Gen` is any osis book abbreviation or the keyword `skip` to skip references that rely on the context book, `if-xpath` is a required keyword, and what follows is any xpath expression. The xpath will be evaluated for each textual reference and if it evaluates as true then the given value will be used as the context book for that reference.' ],
      ['WORK_PREFIX', 'Sometimes textual references are to another work. For instance a Children\'s Bible may contain references to an actual Bible translation. To change the work to which references apply, the WORK_PREFIX setting should be used. It takes the following form:
      \b`WORK_PREFIX: LEZ if-xpath //@osisIDWork=\'LEZCB\'`
      \bWhere `LEZ` is any project code to be referenced, `if-xpath` is a required keyword, and what follows is any xpath expression. The xpath will be evaluated for each textual reference and if it evaluates as true then LEZ will be used as the work prefix for that reference.' ],
      ['SKIP_XPATH', 'When a section or category of text should be skipped by the parser SKIP_XPATH can be used. It takes the following form:
      \b`SKIP_XPATH: ancestor::osis:div[@type=\'introduction\']`
      \bThe given xpath expression will be evaluated for every suspected textual scripture reference, and if it evaluates as true, it will be left alone.' ],
      ['ONLY_XPATH', 'Similar to SKIP_XPATH but suspected textual references will be skipped unless the given xpath expression evaluates as true.' ],
      ['CHAPTER_TERMS', 'A Perl regular expression matching localized words/phrases which will be understood as meaning "chapter". Example:
      \b`CHAPTER_TERMS:(psalm|chap)`' ],
      ['CURRENT_CHAPTER_TERMS', 'A Perl regular expression matching localized words/phrases which will be understood as meaning "the current chapter". Example:
      \b`CURRENT_CHAPTER_TERMS:(this chapter)`' ],
      ['CURRENT_BOOK_TERMS', 'A Perl regular expression matching localized words/phrases which will be understood as meaning "the current book". Example:
      \b`CURRENT_BOOK_TERMS:(this book)`' ],
      ['VERSE_TERMS', 'A Perl regular expression matching localized words/phrases which will be understood as meaning "verse". Example:
      \b`VERSE_TERMS:(verse)`' ],
      ['COMMON_REF_TERMS', 'A Perl regular expression matching phrases or characters which should be ignored within an extended textual reference. When an error is generated because an extended textual reference was incompletely parsed, parsing may have been terminated by a word or character which should instead be ignored. Adding it to COMMON_REF_TERMS may allow the textual reference to parse completely. Example:
      \b`COMMON_REF_TERMS:(but not|a|b)`' ],
      ['PREFIXES', 'A Perl regular expression matching characters or language prefixes that may appear before other terms, including book names, chapter and verse terms etc. These terms are treated as part of the word they prefix but are otherwise ignored. Example:
      \b`PREFIXES:(\(|")`' ],
      ['REF_END_TERMS', 'A Perl regular expression matching characters that are required to end an extended textual reference. Example:
      \b`REF_END_TERMS:(\.|")`' ],
      ['SUFFIXES', 'A Perl regular expression matching characters or language suffixes that may appear after other terms, including book names, chapter and verse terms etc. These terms are treated as part of the word that precedes them but are otherwise ignored. Some languages have many grammatical suffixes and including them in SUFFIXES can improve the parsability of such langauges. Example:
      \b`SUFFIXES:(\)|s)`' ],
      ['SEPARATOR_TERMS', 'A Perl regular expression matching words or characters that are to be understood as separating individual references within an extended reference. Example:
      \b`SEPARATOR_TERMS:(also|and|or|,)`' ],
      ['CHAPTER_TO_VERSE_TERMS', 'A Perl regular expression matching characters that are used to separate the chapter from the verse in textual references. Example:
      \b`CHAPTER_TO_VERSE_TERMS:(:)`' ],
      ['CONTINUATION_TERMS', 'A Perl regular expression matching characters that are used to indicate a chapter or verse range. Example:
      \b`CONTINUATION_TERMS:(to|-)`' ],
      ['FIX', 'If the parser fails to properly convert any particular textual reference, FIX can be used to correct or skip it. It has the following form:
      \b`FIX: Gen.1.5 Linking: "7:1-8" = "<r Gen.7.1>7:1</r><r Gen.8>-8</r>"`
      \bAfter FIX follows the line from the log file where the extended reference of concern was logged. Replace everything after the equal sign with a shorthand for the fix with the entire fix enclosed by double quotes. Or, remove everything after the equal sign to skip the extended reference entirely. The fix shorthand includes each reference enclosed in r tags with the correct osisID.' ],
      ['<osis-abbreviation>', 'To assign a localized book name or abbreviation to the corresponding osis book abbreviation, use the following form:
      \b`Gen = The book of Genesis`
      \bThe osis abbreviation on the left of the equal sign may appear on multiple lines. Each line assigns a localized name or abbreviation on the right to its osis abbreviation on the left. Names on the right are not Perl regular expressions, but they are case insensitive. Listed book names do not need to include any prefixes of `PREFIXES` or suffixes of `SUFFIXES` for the book names to be parsed correctly.' ],
    ], 1))],
  ]],

  ['CF_addFootnoteLinks.txt', [
    ['para', 'When translators include study notes that reference other study notes, this command file can be used to parse references to footnotes and convert them into working hyperlinks. This conversion requires that CF_addScripRefLinks.txt is also performed.' ],
    ['list', ['SETTING', 'DESCRIPTION'], &getList([@CF_ADDFOOTNOTELINKS], [
      ['ORDINAL_TERMS', 'A list of ordinal:term pairs where ordinal is `( \d | prev | next | last )` and term is a localization of that ordinal to be searched for in the text. Example:
      \b`ORDINAL_TERMS:(1:first|2:second|prev:preceding)`' ],
      ['FIX', 'Used to fix a problematic reference. Each instance has the form:
      \b`LOCATION=\'book.ch.vs\' AT=\'ref-text\' and REPLACEMENT=\'exact-replacement\'`
      \bWhere `LOCATION` is the context of the fix, AT is the text to be fixed, and `REPLACEMENT` is the fix. If `REPLACEMENT` is \'SKIP\', there will be no footnote reference link.' ],
      ['SKIP_XPATH', 'See CF_addScripRefLinks.txt'],
      ['ONLY_XPATH', 'See CF_addScripRefLinks.txt'],
      ['FOOTNOTE_TERMS', 'A Perl regular expression matching terms that are to be converted into footnote links.'],
      ['COMMON_TERMS', 'See CF_addScripRefLinks.txt'],
      ['CURRENT_VERSE_TERMS', 'See CF_addScripRefLinks.txt'],
      ['SUFFIXES', 'See CF_addScripRefLinks.txt'],
      ['STOP_REFERENCE', 'A Perl regular expression matching where scripture references stop and footnote references begin. This is only needed if an error is generated because the parser cannot find the transition. For instance: \'See verses 16:1-5 and 16:14 footnotes\' might require the regular expression: `verses[\s\d:-]+and` to delineate between the scripture and footnote references.'],
    ], 1)],
  ]],

  ['CF_addDictLinks.xml', [
    ['para', 'Many Bible translations are accompanied by reference materials, such as glossaries, maps and tables. Hyperlinks to this material, and between these materials, are helpful study aids. Translators may mark the words or phrases which reference a particular glossary entry or map. But often only the location of a reference is marked, while the exact target (the lemma) of the reference is not. Sometimes no references are marked, even though they exist throughout the translation. This command file\'s purpose is to convert all these kinds of textual references into strictly standardized working hyperlinks. '],
    ['para', 'Glossary references that are marked by translators are called explicit references. If the target of an explicit reference cannot be determined, a conversion error is logged. USFM 3 explicit references may include their target lemma in the `lemma` attribute value. If there are multiple sub-publications which share the same lemma in their glossaries, disambiguation may still be required, however. Two additional `\w` tag attributes may be used for disambiguation: `x-context` to specify the context of the target glossary (usually a scope value), and `x-dup` to specify the number of the duplicate lemma as it appears in CF_addDictLinks.xml.'],
    ['para', 'Glossary references that are not marked explicitly by the translators may be parsed from the text using the CF_addDictLinks.xml file. But a classic problem when parsing glossary links is determining the actual meaning of each parsed link in context. For example, a language may use the same word to mean both \'sky\' and \'heaven\', and if the glossary entry is about heaven, then links with the \'sky\' meaning should not be made. Thankfully, AI is perfecty suited to accomplish this difficult task. To use AI, follow these steps:' ],
    ['para', '1) Finish your configuration of CF_addDictLinks.xml and run `sfm2osis` which will add glossary links to the text. The resulting `LOG_sfm2osis.txt` file will be required by the next step.' ],
    ['para', '2) Run `bin/rankGlossaryTerms` which will generate a series of AI prompts in the `ai_prompt_terms` directory. Each of these prompts should be fed to AI (use Google Gemeni which seems to have the best comprehension of smaller languages). The AI should return a comma separated value (csv) text snippet that you will need to append to the `terms.csv` file (the `terms.csv` file will also be found in the `ai_prompt_terms` directory). The purpose of this step is for AI to determine which glossary terms are likely to be have been parsed correctly already, and which will require further scrutiny and filtering.' ],
    ['para', '3) Next run `bin/rankGlossaryLinks` which will generate a new series of AI prompts in the `ai_prompt_links` directory. Just as with step 2, these prompts are to be fed to the AI, but the results should be appended instead to the `links.csv` file in the `ai_prompt_links` directory. The purpose of this step is for AI to determine which individual links should be filtered out by CF_addDictLinks.xml.' ],
    ['para', '4) Finally run `bin/filterAddDictLinks` which will read your completed `terms.csv` and `links.csv` files and write the required `context` and `notContext` attributes to your CF_addDictLinks.xml file. Now, future runs of `sfm2osis` will apply the AI updated CF_addDictLinks.xml, filtering glossary links according to their individual meaning.' ],
    ['para', 'Marked and unmarked references are parsed from the text using the match elements of the CF_addDictLinks.xml file. Element attributes in this XML file are used to control where and how the match elements are to be used. Letters in parentheses indicate the following attribute value types:' ],
    ['list', ['' ,''],
    [
      ['(A)', 'value is the accumulation of the element\'s own value and any ancestor element values. But a positive attribute (one whose name doesn\'t begin with \'not\') will cancel any negative attribute ancestors.' ],
      ['(B)', 'true or false' ],
      ['(C)', 'one or more space separated osisRef values OR one or more comma separated Paratext references.' ],
      ['(R)', 'one or more space separated osisRef values' ],
      ['(X)', 'xpath expression' ],
    ]],
    ['list', ['ATTRIBUTE', 'DESCRIPTION'], &addAttributeType(&getList([ sort keys %{$CF_ADDDICTLINKS{'attributes'}} ], [
      ['osisRef', 'This attribute is only allowed on `entry` elements and is required. It contains a space separated list of work prefixed osisRef values which are the target(s) of the entry\'s child `match` elements.' ],
      ['noOutboundLinks', 'This attribute is only allowed on `entry` elements. It prohibits the parser from parsing the entry\'s own glossary text for links. Thus there may be reference links to the entry, but the entry text itself will not be parsed for outgoing links to anything else.' ],
      ['multiple', 'If the value is `false`, only the first match candidate for an entry will be linked per chapter or keyword. If `match`, the first match candidate per match element may be linked per chapter or keyword. If `true`, there are no such limitations.' ],
      ['onlyExplicit', 'If the value is `true` (or else contains a context matching the text node) the `match` element will only be applied to explicitly marked references.' ],
      ['notExplicit',  'If the value is `true` (or else contains a context matching the text node) the `match` element will not be applied to explicitly marked references.' ],
      ['context',    'The `match` element will only be applied to text nodes included in this context value.' ],
      ['notContext', 'The `match` element will not be applied to text nodes included in this context value.' ],
      ['XPATH',    'The `match` element will only be applied to text nodes for which this xpath value evaluates as true.' ],
      ['notXPATH', 'The `match` element will not be applied to text nodes for which this xpath value evaluates as true.' ],
      ['dontLink', 'If `true`, then the `match` element will instead undo reference links, rather than create them.' ],
      ['onlyOldTestament', 'If `true`, the `match` element will only be applied to text nodes in the Old Testament.' ],
      ['onlyNewTestament', 'If `true`, the `match` element will only be applied to text nodes in the New Testament.' ],
    ], 1))],
    ['list', ['ELEMENT', 'DESCRIPTION'], &getList($CF_ADDDICTLINKS{'elements'}, [
      ['addDictLinks', 'The root element.' ],
      ['div', 'Used to organize groups of entries' ],
      ['entry', 'Text matching any child match element will be linked with the osisRef attribute value.' ],
      ['name', 'The name of the parent entry.' ],
      ['match', 'Contains a Perl regular expression used to search text for links to the parent entry. For a match element to create a link, its attributes and those of its ancestor elements must be properly satisfied.' ],
    ])],
    ['para', 'NOTE: For case insensitive matches to work, all match text must be surrounded by the `\Q...\E` quote operators. If a match is failing, consider this first. This is not a normal Perl rule, but is required because Perl doesn\'t properly handle case for some languages. Match patterns can be any Perl regex, but only the `i` flag is supported. The last matching parenthetical group will become the text of the link, unless there is a group named `link` (using Perl\'s `?\'link\'` notation) in which case that group will become the text of the link.' ],
  ]],
],

'osis2osis' => [

  ['SYNOPSIS', [
    ['para', 'When a translation is to be converted into multiple scripts, osis2osis can be used to simplify the work of conversion. The osis2osis program is flexible and controlled by CF_osis2osis.txt. Source script SFM may be converted using sfm2osis, then the resulting OSIS file and the source script\'s `config.conf` may be converted directly to the other scripts using osis2osis.' ],
    ['para', 'The osis2osis script can also be used to convert all control files from one script to another, allowing sfm2osis to subsequently create the OSIS file. This is useful when translators provide multiple sets of source files of different scripts, so that only control files need to be converted from one script to another.' ],
  ]],

  ['CF_osis2osis.txt', [
    ['para', 'The following settings are supported:' ],
    ['list', ['SETTING', 'DESCRIPTION'], &getList(\@CF_OSIS2OSIS, [
      ['Config\[.+\]', 'Set the value of a config entry. The `config.conf` file itself should be converted using `CC: config.conf`. An entry for a particular section can be set using `Config[<section>+<entry>]: <value>`' ],
      ['SkipNodesMatching', 'Only applies in Mode[transcode]. Don\'t convert the text of nodes selected by an xpath expression.' ],
      ['SkipStringsMatching', 'Only applies in Mode[transcode]. Don\'t convert the text of strings matching a Perl regular expression.' ],
      ['CC', 'Convert control and project files using the previously selected MODE. The path is relative to the source project and should not begin with `.` or `/`. The keyword `DICTMOD` can be used in place of the dictionary subdirectory. Example: `CC: DICTMOD/images/*`' ],
      ['CCOSIS', 'Re-process another project\'s OSIS file after applying the previously selected MODE. Examples: `CCOSIS: <code>` or `CCOSIS: <code>DICT`' ],
      ['INOSIS', 'Process an existing raw OSIS file, by adding header, osisIDs, checking references, etc. Examples: `INOSIS: ./html/html2osis.xsl`' ],
      ['SourceProject', 'A required entry specifying the source project to convert from.' ],
      ['Mode[cctable]', 'Use a CC table to do the conversion. CC tables are no longer supported by SIL. Use Mode[script] instead.' ],
      ['Mode[script]', 'Use the given script to do the conversion. The script path is relative to the project directory. The script needs to take two arguments: input-file and output-file' ],
      ['Mode[transcode]', 'Use the function `transcode(<string>)` defined in the Perl script whose path is given. Example: `Mode[transcode]: script.pl`' ],
      ['Mode[copy]', 'Copy the listed file or file glob from the source project to the current project. Files could be images, css, etc. Paths are relative to their project main directory.' ],
    ])],
  ]],
],

'osis2ebooks' => [

  ['SYNOPSIS', [
    ['para', 'Create epub and azw3 eBooks from OSIS files. Once Paratext SFM files have been converted to OSIS XML, eBooks can be created from the OSIS sources. Both the MAINMOD and DICTMOD OSIS files are integrated into an eBook publication. If there are sub-publications as part of the translation, eBooks for each of these will also be created. Optionally a separate eBook for each Bible book may be created.' ],
    ['para', 'The following `config.conf` entries control eBook production:' ],
    ['list', ['ENTRY', 'DESCRIPTION'], [
      ['MakeTypes', 'HELP(sfm2osis;config.conf;MakeTypes)' ],
      ['MakeSet[comp]', 'HELP(sfm2osis;config.conf;MakeSet[comp])' ],
      ['MakeSet[full]', 'HELP(sfm2osis;config.conf;MakeSet[full])' ],
      ['MakeSet[book]', 'HELP(sfm2osis;config.conf;MakeSet[book])' ],
    ]],
  ]],

],

'osis2html' => [

  ['SYNOPSIS', [
    ['para', 'Create HTML from OSIS files. Once Paratext SFM files have been converted to OSIS XML, HTML can be created from the OSIS sources. Both the MAINMOD and DICTMOD OSIS files are integrated together with a table-of-contents and comprehensive navigational links.' ],
  ]],

],

'osis2sword' => [

  ['SYNOPSIS', [
    ['para', 'Create CrossWire SWORD modules from OSIS files. Once Paratext files have been converted to OSIS XML, CrossWire SWORD modules may be created. A Bible, GenBook or Commentary SWORD module will be generated from the MAINMOD OSIS file. If there is a DICTMOD OSIS file it will be converted to a dictionary SWORD module. The two SWORD modules will be integrated together by a table-of-contents, glossary and navigational links that will appear in each Bible book introduction and dictionary keyword. '],
  ]],

],

'osis2gobible' => [

  ['SYNOPSIS', [
    ['para', 'Create Java-ME JAR apps from OSIS files. Once Paratext files have been converted to OSIS XML, osis2gobible utilizes Go Bible Creator to produce these apps for feature phones. '],
    ['para', 'Default control files will be copied from a `defaults` directory (see HELPREF(defaults)). This includes the Go Bible Creator user interface localization file and the app icon. These files may be customized per project, or customized for a group of projects, depending on which `defaults` directory is used.' ],
    ['para', 'Jar files whose file name contains a number are maximum 512kb in size, for phones with Jar size limitations. Jar files ending with `_s` have simplified character sets, for phones with character limitations. Character set transliteration for simplified and normal GoBible character sets is controlled by these `defaults` files: PATH(gobible/<type>Char.txt) where `<type>` is `simple` or `normal`. ' ],
  ]],

],

'CrossWire' => [

  ['Non-standard config.conf entries', [
    ['para', 'The following are SWORD `config.conf` entries which are not part of the CrossWire standard.' ],
    ['list', ['ENRTY', 'DESCRIPTION'], &getList(\@SWORD_OC_CONFIGS, [
      ['KeySort', 'HELP(sfm2osis;config.conf;KeySort)' ],
      ['AudioCode', 'HELP(sfm2osis;config.conf;AudioCode)' ],
      ['Scope', 'HELP(convert;scope)' ],
      ['ChapterScopes', 'The Bible scope of each General Book chapter which has parallel reference titles (such as those of Children\'s Bibles and Bible Stories). The xulsword front-end uses it to track the chapters together with Bibles. It is auto-generated as a JSON object on a single line. Each key is the order path of a chapter, where the first chapter of each parent is 1 and the introduction to a parent is 0. Each value is a space separated list of OSIS references. Example: `{"1/2/1":"Gen.1.26-Gen.1.31 Gen.2.7-Gen.2.22"}`' ],
    ], 1)],
  ]],

],

);

# Search for a particular key in %HELP and return all matching values as
# a formatted string. Key can be a script name, a heading/sub-heading,
# or the key of any 'list'. Or, it can be a combination of each,
# separated by semi-colons as: <script>;<heading>;<entry> where they
# must be included in that order but entry is optional, and also 'all'
# can be used in place of any particular value. If no key is provided,
# the entire help contents will be dumped.
# If $errorOnFail is set and $lookup is not found, an error is thrown.
# If $lookup is prepended with TEST: then 'yes' will be returned if it
# exists in help.
# If $returnFirstPara is set only the first paragraph will be returned
# of the total that otherwise would have been returned.
sub help {
  my $lookup = shift;
  my $errorOnFail = shift;
  my $returnFirstPara = shift;

  my $test = ($lookup =~ s/^TEST:/$1/ ? 1:0);

  # Dump entire help documentation
  if (!$lookup) {
    my %check = map {$_} keys %HELP;
    my $r;
    foreach my $s (@CONV_OTHER, @CONV_OSIS, @CONV_PUBS, 'CrossWire') {
      delete($check{$s});
      if ($HELP{$s}[0][1][0][1] =~ /^For \S+ help see/) {next;}
      $r .= &help("$s;", 1);
    }
    if (keys %check) {
      &ErrorBug("Extra help:" . join(', ', keys %check), 1);
    }

    return $r;
  }

  my $search;
  my $script;  # undef is all
  my $heading; # undef is all
  my $entry;
  if ($lookup =~ /;/) {
    my @p = split(/\s*;\s*/, $lookup);
    if (@p[0] && @p[0] !~ /^all$/i) {$script = @p[0];}
    if (@p[1] && @p[1] !~ /^all$/i) {$heading = @p[1];}
    if (@p[2]) {$entry = @p[2];}
  }
  else {
    $search = $lookup;
  }

  # Check for a global variable request
  if ($search) {
    no strict 'refs';
    my $v = uc($search);
    my $t = ($v =~ s/^([%@\$])// ? $1:'');
    my $r;
    if ((!$t || $t eq '@') && @$v) {
      $r .= "\@$v : " . join(', ', @$v);
    }
    elsif ((!$t || $t eq '$') && $$v) {
      $r .= "\$$v : $$v";
    }
    elsif ((!$t || $t eq '&') && defined(&$v)) {
      $r .= "\&$v() : " . &$v();
    }
    if ($r) {
      if ($test) {
        return 'yes';
      }
      elsif ($returnFirstPara) {
        $r =~ s/^.*?: //;
        return $r;
      }
      else {
        return $r . "\n";
      }
    }
  }

  my $r;
  foreach my $s (sort keys %HELP) {

    # Check script
    if ( &search($search, $s) ||
        !$heading && !$entry && &search($script, $s) ) {
      if ($test) {return 'yes';}

      $r .= &format($s, 'title');

      foreach (@{$HELP{$s}}) {$r .= &helpHeading($_);}

      next;
    }
    if ($script && lc($s) ne $script) {next;}

    foreach my $headP (@{$HELP{$s}}) {

      # Check heading
      if (&search($search, $headP->[0]) ||
          !$entry && &search($heading, $headP->[0])) {
        if ($test) {return 'yes';}

        $r .= &format($s, 'title');

        $r .= &helpHeading($headP);

        next;
      }

      my ($subheading, $insub);
      foreach my $subP (@{$headP->[1]}) {

        # Check sub-heading
        if ($subP->[0] eq 'sub-heading') {
          $subheading = $subP->[1];
          $insub = 0;
          if (&search($search, $subP->[1]) ||
              !$entry && &search($heading, $subheading)) {
            if ($test) {return 'yes';}
            $insub = 1;
            $r .= &format(join(' / ', $s, $headP->[0]), 'title');
          }
        }
        if ($insub) {
          if ($subP->[0] eq 'list') {
            $r .= &helpList($subP->[1], $subP->[2]);
          }
          elsif ($subP->[0] eq 'para' && $returnFirstPara) {
            return $subP->[1];
          }
          else {
            $r .= &format($subP->[1], $subP->[0]);
          }
          next;
        }

        if ($subP->[0] ne 'list') {next;}

        # Check key
        foreach my $rowP (@{$subP->[2]}) {
          if (( &search($search, $rowP->[0]) ||
             (  &search($entry, $rowP->[0]) &&
             (    &search($heading, $headP->[0]) ||
                  &search($heading, $subheading)
             ))) && $rowP->[1] !~ /^\s*(see\s*)?(HELP|HELPREF)\([^\)]*\)\s*$/ ) {
            if ($test) {return 'yes';}

            $r .= &format(join(' / ', $s, $headP->[0], $subheading), 'title');

            $r .= &helpList($subP->[1], [[ $rowP->[0], $rowP->[1] ]]);

            if ($returnFirstPara) {
              return $rowP->[1];
            }
          }
        }
      }
    }
  }

  if (!$r) {
    $r = "No help found for '$lookup'.\n";
    if ($errorOnFail) {&Error($r);}
  }

  return $r;
}

sub search {
  my $for = quotemeta(shift);
  my $in = shift;

  if (!$for) {return;}

  return $in =~ /$for/i;
}

sub helpHeading {
  my $headingAP = shift;

  my $r = &format($headingAP->[0], 'heading');

  foreach my $s (@{$headingAP->[1]}) {
    if ($s->[0] eq 'list') {
      $r .= &helpList($s->[1], $s->[2]);
    }
    else {
      $r .= &format($s->[1], $s->[0]);
    }
  }

  return $r;
}

sub helpList {
  my $listheadAP = shift;
  my $listAP = shift;

  my $sep = ' -';

  # find column 1 width
  my $left = 0;
  foreach my $row (@{$listAP}) {
    if ($left < length($row->[0])) {$left = length($row->[0]);}
  }

  my $r = &helpListRow( $listheadAP->[0],
                        $listheadAP->[1],
                        $left,
                        ' ' x length($sep));

  foreach my $row (@{$listAP}) {
    $r .= &helpListRow($row->[0], $row->[1], $left, $sep) . "\n";
  }
  $r .= "\n";

  return $r;
}

sub helpListRow {
  my $key = shift;
  my $description = shift;
  my $left = shift;
  my $sep = shift;

  if (!$key && !$description) {return '';}

  if ($left > 28) {$left = 28;}

  return sprintf("%-${left}s%s%s",
    $key,
    ($description ? $sep : ''),
    &para( $description, -1, $left + length($sep), undef, 1 ));
}

# Special help tags which can be rendered differently for various
# output formats, or require late rendering.
sub helpTags {
  my $t = shift;

  # HELP(<script>;<heading>;<key>?)
  # Copy of help:
  # These are done first since they add raw &help() text which may
  # include other tags.
  $t =~ s/HELP\((.*?)\)/&help($1,1,1)/seg;

  # PATH(<encoded-path>?)
  # Local file paths:
  $t =~ s/PATH\((.*?)\)/
    my $p = $1;
    my $e;
    my $r = &const($p,\$e);
    '`' . &helpPath($e ? $r : &shortPath($r)) . '`'/seg;

  # HELPREF(blah)
  # Reference to help:
  $t =~ s/HELPREF\((.*?)\)/&helpRef($1)/seg;

  # Hyperlinks: [<text>?](<href>)
  $t =~ s/\[([^\]]*)\]\(([^\)]+)\)/($1 ? $1:$2)/seg;

  return $t;
}

sub helpRef {
  my $ref = shift;

  my $r = "`$0 -h";

  if ($ref) {$r .= ' ';}
  if ($ref =~ /[\s\@\$\%]/) {$r .= "'";}
  if ($ref) {$r .= $ref;}
  if ($ref =~ /[\s\@\$\%]/) {$r .= "'";}

  $r .= '`';

  # Check for bad help references
  if ($ref && $ref !~ /</ && &help("TEST:$ref") ne 'yes') {
    &ErrorBug("Missing help reference: $ref ->".&help($ref), 1);
  }

  return $r;
}

sub helpPath {
  my $p = shift;

  return join(' / ', split(/\s*[\/\\](?!\|)\s*/, $p));
}

sub format {
  my $text = &helpTags(shift);
  my $type = shift;

  if (!$text) {return;}

  my @args; if ($type =~ s/:(.+)$//) {@args = split(/,/, $1);}

  if ($type eq 'title') {
    return "----- $text -----\n\n";
  }
  elsif ($type eq 'heading') {
    return $text . "\n" . '-' x length($text) . "\n";
  }
  elsif ($type eq 'sub-heading') {
    return $text . "\n";
  }
  elsif ($type eq 'para') {
    return &para($text, @args);
  }
  else {
    &ErrorBug("Unknown format type $type, '$text'");
  }

  return $text;
}


# Return a formatted paragraph of string t. Whitespace is first norm-
# alized in the string. $indent is the first line indent, $left is the
# left margin, and $width is the width in characters of the paragraph.
# $indent of -1 means output starts with the first character of $t (or
# -$left in other words). The special tag \b will be rendered as a
# blank line with the paragraph.
sub para {
  my $t = &helpTags(shift);
  my $indent = shift; if (!defined($indent)) {$indent = 0;}
  my $left   = shift; if (!defined($left))   {$left   = 0;}
  my $width  = shift; if (!defined($width))  {$width  = 72;}
  my $noBlankLine = shift;

  $t =~ s/\s*\n\s*/ /g;
  $t =~ s/(^\s*|\s*$)//g;

  if ($indent == -1) {
    $indent = 0;
  }
  else {
    $indent = $left + $indent;
  }
  if ($indent) {$t = ' ' x $indent . $t;}

  my $tab = ' ' x $left;

  my $w = $width - $left - 12;

  my $out;
  my $i = $w + $indent;
  foreach my $sec (split(/(\s*\\b\s*)/, $t)) {
    if ($sec =~ /\\b/) {$out .= ' ' x $left; next;}
    while ($sec =~ s/^(.{$i}\S*\s+)//) {
      $out .= "$1\n$tab";
      $i = $w
    }
    $out .= $sec . "\n";
  }
  if (!$noBlankLine) {$out .= "\n";}

  return $out;
}

# Return a pointer to an array of help-list rows. Each key in $keyAP
# becomes the key of a new row in the help-list, while the description
# is a combination of deprecation message, any matching key description
# found in $descAP and any matching default value in %CONFIG_DEFAULTS.
# Any unused descriptions left in $descAP will generate an error.
sub getList {
  my $keyAP = shift;
  my $descAP = shift;
  my $sort = shift;

  my $defRE = &configRE(keys %CONFIG_DEFAULTS);
  my $depRE = &configRE(@CONFIG_DEPRECATED);

  my @out;
  # Go through all required keys (some may be MATCHES keys)
  foreach my $k ( $sort ? sort {($a =~ /^MATCHES:(.*)$/ ? $1 : $a) cmp
                                ($b =~ /^MATCHES:(.*)$/ ? $1 : $b)}
                  @{$keyAP} : @{$keyAP} ) {
    my $key = $k;

    # Look for one or more matching description keys
    my @desc;
    if ($key =~ s/^MATCHES://) {
      foreach my $kdP (@{$descAP}) {
        if ($kdP->[0] =~ /^($key)$/ || $kdP->[0] eq $key) {
          push(@desc, $kdP->[0]);
        }
      }
    }
    else {push(@desc, $key);}

    # Output one row for each matching description
    foreach my $k2 (sort @desc) {

      my $descP; foreach my $kdP (@{$descAP}) {
        if ($kdP->[0] eq $k2) {$descP = $kdP; $kdP = undef;}
      }

      my $pkey = ($descP->[0] ? $descP->[0] : $key);

      my $pdep = ($key =~ /^($depRE)$/ ? 'DEPRECATED. ' : '');

      my $pdesc = ($descP->[1] ? $descP->[1] . ' ' : '');

      my $pdef;
      if ($pkey =~ /^($defRE)$/) {$pdef = $CONFIG_DEFAULTS{$pkey};}
      if ($pdef =~ /DEF$/) {$pdef = '';}
      $pdef = ($pdef ? "Default is `$pdef`.":'');

      # Don't include deprecated list entries
      if ($pdep) {next;}

      push(@out, [ $pkey, $pdep.$pdesc.$pdef ]);
    }
  }

  foreach (@{$descAP}) {
    if (ref($_) && ($_->[0] || $_->[1])) {
      &ErrorBug("Unused help description: '".$_->[0]."', '".$_->[1]."'\n");
    }
  }

  return \@out;
}

sub getConversionArgs {

  my %all;
  # 'osis' will be resolved later to the particular conversion required
  # for a project.
  foreach ('osis', @CONV_OSIS) {
    $all{$_}++;
  }
  foreach ('all', &PUB_TYPES()) {
    $all{'sfm'.'2'.$_}++;
    $all{'osis'.'2'.$_}++;
  }

  return \%all;
}

sub configList {
  my @list = (@SWORD_CONFIGS,
              @SWORD_OC_CONFIGS,
              @OC_CONFIGS,
              @OC_SYSTEM_CONFIGS);

  # Subtract these entries from the list
  my @remove = (@SWORD_AUTOGEN_CONFIGS,
                @SWORD_NOT_SUPPORTED,
                @OC_DEVEL_CONFIGS);

  # But include these auto-gen SWORD entries anyway
  my @keep = ('PreferredCSSXHTML');

  my @final;
LIST:
  foreach my $l (@list) {
    foreach my $r (@remove) {
      foreach my $k (@keep) {
        if ($l eq $k) {
          push(@final, $l);
          next LIST;
        }
      }
      if ($l eq $r) {next LIST;}
    }
    push(@final, $l);
  }

  @final = sort @final;

  return \@final;
}

# Adds an entry type code to each key of the config.conf list.
sub addConfigType {
  my $aP = shift;

  my @re = (
    ['S', &configRE(@OC_SYSTEM_CONFIGS)],
    ['L', &configRE(@SWORD_LOCALIZABLE_CONFIGS, @OC_LOCALIZABLE_CONFIGS)],
    ['C', &configRE(@CONTINUABLE_CONFIGS)],
    ['W', &configRE(@SWORD_CONFIGS)],
    ['P', &configRE(@OC_SYSTEM_PATH_CONFIGS)],
    ['U', &configRE(@OC_URL_CONFIGS)],
  );

  foreach my $rP (@{$aP}) {
    my @types;
    foreach my $t (sort { $a->[0] cmp $b->[0] } @re) {
      my $a = $t->[1];
      if ($rP->[0] =~ /$a/) {push(@types, $t->[0]);}
    }
    if (@types) {
      $rP->[0] .= ' ('.join('', @types).')';
    }
  }

  return $aP;
}

sub addDirectiveType {
  my $aP = shift;

  my @re = (
    ['P', &configRE(@{$ID_DIRECTIVES{'placement'}})],
    ['M', &configRE(@{$ID_DIRECTIVES{'mark'}})],
  );

  foreach my $rP (@{$aP}) {
    my @types;
    foreach my $t (@re) {
      my $a = $t->[1];
      if ($rP->[0] =~ /$a/) {push(@types, $t->[0]);}
    }
    if (@types) {
      $rP->[0] .= ' ('.join('', @types).')';
    }
  }

  return $aP;
}

# Adds an attribute type code to each key of an attribute list.
sub addAttributeType {
  my $aP = shift;

  my %t = (
    'boolean'    => 'B',
    'osisRef+'   => 'R',
    'xpath'      => 'X',
    'context'    => 'C',
    'cumulative' => 'A',
    'match',
  );

  foreach my $rP (@{$aP}) {
    my %types;
    if ($CF_ADDDICTLINKS{'attributes'}{$rP->[0]}) {
      foreach my $at (split(/\|/,
          $CF_ADDDICTLINKS{'attributes'}{$rP->[0]})) {
        $types{$at}++;
      }
    }

    if (! keys %types) {next;}

    my $ts =
      join('', sort map((exists($t{$_}) ? $t{$_} : 'x'), keys %types));
    if ($ts) {$rP->[0] .= " ($ts)";}
    if ($ts =~ /x/) {
      &ErrorBug("Missing attribute type $ts: ".join(', ', keys %types), 1);
    }
  }

  return $aP;
}

# Adds the 'multi' type to applicable addScripRefLinks values.
sub addMultiType {
  my $aP = shift;

  foreach my $rP (@{$aP}) {
    if ($CF_ADDSCRIPREFLINKSMULTI{$rP->[0]}) {
      $rP->[0] .= " (multi)";
    }
  }

  return $aP;
}

sub usage {
  my $r = "\nUSAGE: $SCRIPT_NAME ";

  my %p; my $c;
  foreach my $t ('argument', 'option', 'switch') {
    foreach my $s ('all', $SCRIPT_NAME) {
      foreach my $a (sort keys %{$ARG{$s}{$t}}) {
        if ( $s eq 'all' && exists($ARG{$SCRIPT_NAME}{$t}{$a}) ) {
          next;
        }
        my @a = @{$ARG{$s}{$t}{$a}};

        my $sub = ( $t eq 'switch' ? "-$a" :
                  ( $t eq 'option' ? "-$a ".@a[2] : @a[2] ));

        # Set the sort order using numbered hash keys
        my $k1 = ($t eq 'switch'   ? 100 : ($t eq 'option' ? 1000: 10000));
        my $k2 = ($t eq 'argument' ? 100 : ($t eq 'switch' ? 1000: 10000));

        $p{'tem'}{ ($k1 + $c) } = "[$sub]";
        $p{'exp'}{ ($k2 + $c) }{$sub} = @a[3];
        $c++;
      }
    }
  }

  my $l = 0; foreach (keys %{$p{'tem'}}) {
    if ($l < length($p{'tem'}{$_})-2) {$l = length($p{'tem'}{$_})-2;}
  }

  my $tem =
    join(' ', map($p{'tem'}{$_}, sort {$a <=> $b} keys %{$p{'tem'}}));

  my $exp;
  foreach my $i (sort {$a <=> $b} keys %{$p{'exp'}}) {
    foreach my $s (sort keys %{$p{'exp'}{$i}}) {
      $exp .= sprintf('%-'.$l."s : %s\n",
              $s, &usagePrint(($l+3), 72, $p{'exp'}{$i}{$s}));
    }
  }

  $r .= "$tem\n\n$exp\n";

  return $r;
}

sub usagePrint {
  my $tablen = shift;
  my $width = shift;
  my $string = shift;

  my $chars = ($width - 12 - $tablen);
  my $tab = (' ' x $tablen);
  $string =~ s/(.{$chars}\S*)\s/$1\n$tab/g;

  return $string;
}

# Read all arguments in @_ and set all argument globals. Return a hash
# containing supplied arguments. If unexpected arguments are found an
# abort message is printed and an abort flag is set.
sub arguments {
  no strict 'refs';

  # First set globals to default values
  foreach my $s ('all', $SCRIPT_NAME) {
    foreach my $t (sort keys %{$ARG{$s}}) {
      foreach my $a (sort keys %{$ARG{$s}{$t}}) {
        my $n = @{$ARG{$s}{$t}{$a}}[0];
        my $v = @{$ARG{$s}{$t}{$a}}[1];
        if (@{$ARG{$s}{$t}{$a}}[2] =~ /^(file|dir)$/) {
          $$n = &argPath($v);
        }
        else {$$n = $v;}
      }
    }
  }

  my $switchRE = join('|', map(keys %{$ARG{$_}{'switch'}}, 'all', $SCRIPT_NAME));
  my $optionRE = join('|', map(keys %{$ARG{$_}{'option'}}, 'all', $SCRIPT_NAME));

  my %args = ( 'abort' => 1 );

  # Now update globals based on the provided arguments.
  my $argv = shift;
  my @a = ('first', 'second'); $a = 0;
  my ($aP, $arg, $value, $type);
  while ($argv) {
    if ($argv =~ /^\-(\S*)/) {
      my $f = $1;
      if ($f =~ /^($switchRE)$/) {
        $arg = $1;
        $type = 'switch';
        $aP = &getArg($type, $arg);
        $value = undef;
      }
      elsif ($f =~ /^($optionRE)$/) {
        $arg = $1;
        $type = 'option';
        $aP = &getArg($type, $arg);
        if ($aP->[2] =~ /^\[/ &&
            ( !defined(@_[0]) || @_[0] =~ /^[-\.\/]/) ) {$value = undef;}
        else {
          $value = shift;
          if (!$value || $value =~ /^\-/) {
            print "\nABORT: option -$f needs a value\n";
            return %args;
          }
        }
      }
      else {
        print "\nABORT: unhandled option: $argv\n";
        return %args;
      }
    }
    else {
      $arg = @a[$a];
      $value = $argv;
      $type = 'argument';
      $aP = &getArg($type, $arg);
      if (@a[$a]) {$a++;}
      else {
        print "\nABORT: too many arguments.\n";
        return %args;
      }
    }

    my $var = $aP->[0];

    # Apply arg type special handling
    if ($type eq 'switch') {$value = !$$var;}

    elsif ($aP->[2] =~ /^(file|dir)$/) {$value = &argPath($value);}

    elsif ($aP->[2] eq 'rx') {
      $value = $value . ($value =~ /^\w+(?<!DICT)$/ ? '(DICT)?' : '');
    }

    $$var = $value;
    $args{$arg} = $value;

    $argv = shift;
  }
  delete($args{'abort'});

  &DebugListVars("AFTER &arguments() WHERE\n$SCRIPT_NAME arguments", 'HELP',
    'INPD', 'LOGFILE', 'NO_ADDITIONAL', 'CONVERSION', 'MODRE',
    'SKIPRE');

  return %args;
}

# Write an argument hash $hP as a command line string.
sub writeArgs {
  my $hP = shift;

  my $cmd;
  foreach my $a (sort keys %{$hP}) {
    if (&optType($a) eq 'argument') {next;}

    $cmd .= "-$a ";
    if (&optType($a) eq 'option') {
      $cmd .= "$hP->{$a} ";
    }
  }
  foreach my $a (sort keys %{$hP}) {
    if (!$hP->{$a} || &optType($a) ne 'argument') {next;}
    $cmd .= "'$hP->{$a}' ";
  }

  return $cmd;
}

# Get the current type of a given argument name
sub optType {
  my $as = shift;

  my $r;
  foreach my $s ('all', $SCRIPT_NAME) {
    foreach my $t (sort keys %{$ARG{$s}}) {
      foreach my $a (sort keys %{$ARG{$s}{$t}}) {
        if ($a eq $as) {$r = $t;}
      }
    }
  }

  return $r;
}

# Get the current %ARG definition for a given type and argument name.
sub getArg {
  my $type = shift;
  my $arg = shift;

  my $aP = $ARG{$SCRIPT_NAME}{$type}{$arg};
  if (!ref($aP)) {
    $aP = $ARG{'all'}{$type}{$arg};
  }

  return $aP;
}
