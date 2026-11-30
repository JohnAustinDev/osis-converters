<?xml version="1.0" encoding="UTF-8" ?>
<stylesheet version="2.0"
 xpath-default-namespace="http://www.bibletechnologies.net/2003/OSIS/namespace"
 xmlns="http://www.w3.org/1999/XSL/Transform"
 xmlns:oc="http://github.com/JohnAustinDev/osis-converters"
 xmlns:me="http://github.com/JohnAustinDev/osis-converters/sword.xsl"
 xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
 xmlns:xs="http://www.w3.org/2001/XMLSchema"
 exclude-result-prefixes="#all">

  <!-- Prepare osis-converters OSIS for import using CrossWire tei2mod
  (after running ModuleTools osis2sword.xsl) -->

  <!-- SWORD requires the fixed (or fitted) verse system rather than the
  customized verse system -->
  <import href="./fittedVerseSystem.xsl"/>

  <import href="./whitespace.xsl"/>

  <!-- Filter out any marked elements which are not intended for this
  conversion -->
  <import href="./conversion.xsl"/>

  <variable name="type" select="/osis/osisText/header/work
    [@osisWork = /osis/osisText/@osisIDWork]
    /type/string()"/>
  <variable name="isGenBook" as="xs:boolean" select="
      /osis/osisText/header/work[@osisWork = /osis/osisText/@osisIDWork]
      /type/@type = ('x-childrens-bible', 'x-generic-book')"/>
  <variable name="removedFeatureRefs" as="xs:string*" select="
      $MAINMOD_DOC/descendant::*[@osisID]
      [ancestor::div[@annotateType='x-feature'][@annotateRef='INT']]
      /oc:osisRef(@osisID, $MAINMOD)"/>
  <variable name="removedDictNonGloss" as="xs:string*" select="
      $DICTMOD_DOC/descendant::*[@osisID]
      [not(ancestor::div[@type = 'glossary'])]
      /oc:osisRef(@osisID, $DICTMOD)"/>
  <variable name="reftext" select="
      for $i in ($REF_introductionINT, $REF_dictionary)
      return oc:decodeOsisRef(tokenize($i, ':')[2])"/>

  <template match="/"><call-template name="sword.xsl"/></template>

  <!-- Do multiple passes over the data -->
  <template mode="sword.xsl" match="/" name="sword.xsl">
    <message>NOTE: Running sword.xsl</message>

    <variable name="fittedvsys"><apply-templates mode="fittedVerseSystem.xsl" select="."/></variable>
    <variable name="conversion"><apply-templates mode="conversion.xsl"        select="$fittedvsys"/></variable>
    <variable name="sword">     <apply-templates mode="sword"                 select="$conversion"/></variable>
    <variable name="dashPrefix"><apply-templates mode="dashPrefix"            select="$sword"/>     </variable>
    <variable name="whitespace"><apply-templates mode="whitespace.xsl"        select="$dashPrefix"/></variable>
    <sequence select="$whitespace"/>

    <variable name="removedINT" select="descendant::div[$type = 'Bible'][@annotateType='x-feature'][@annotateRef='INT']"/>
    <if test="$removedINT">
      <call-template name="Note">
<with-param name="msg">Removed <value-of select="count($removedINT)"/> Bible INT feature div(s).</with-param>
      </call-template>
    </if>
  </template>

  <!-- By default copy everything as is -->
  <template mode="sword dashPrefix" match="node()|@*">
    <copy><apply-templates mode="#current" select="node()|@*"/></copy>
  </template>

  <!-- Remove bookGroups other than OT and NT since SWORD uses only these two -->
  <template mode="sword" match="div[@type='bookGroup'][not(@osisID = ('OT', 'NT'))]"/>

  <!-- Remove all non-Bible material that is not within a glossary div -->
  <template mode="sword" match="div[$type = 'Glossary'][parent::osisText][not(@type = 'glossary')]"/>

  <!-- Remove duplicate glossary keywords (since the aggregated glossary is used) -->
  <template mode="sword" match="div[contains(@type, 'duplicate')][ancestor::div[@type='glossary']]"/>

  <!-- Remove duplicate material in Bibles that is also included in the
  dictionary module for the INT feature -->
  <template mode="sword" match="div[$type = 'Bible'][@annotateType='x-feature'][@annotateRef='INT']"/>

  <!-- Remove chapter navmenus from Bibles (SWORD front-ends handle this
  functionality)-->
  <template mode="sword" match="list[$type = 'Bible'][@subType='x-navmenu'][following-sibling::*[1][self::chapter[@eID]]]"/>

  <!-- Remove x-external attribute since SWORD handles them like any
  other reference -->
  <template mode="sword" match="@subType[. = 'x-external'][parent::reference]"/>

  <!-- Remove annotateRef which causes osis2mod import errors when there
  are non-scripture ref values, and remove annotateType, since neither
  attribute applies to SWORD -->
  <template mode="sword" match="@annotateType | @annotateRef"/>

  <!-- Remove composite cover images from SWORD modules -->
  <template mode="sword" match="figure[@subType='x-comp-publication']"/>

  <!-- Remove empty titles/index etc, which break some front ends -->
  <template mode="sword" match="title[not(normalize-space(string()))] | index"/>

  <!-- Remove TOC milestones, which are not supported for SWORD -->
  <template mode="sword" match="milestone[starts-with(@type, 'x-usfm-toc')]"/>

  <!-- Remove osisRefs targeting removed Bible INT divs and DICTMOD non-glossary targets -->
  <template mode="sword" match="@osisRef">
    <variable name="osisRef0"
      select="oc:filter_osisRef(., true(),
      ($removedFeatureRefs, $removedDictNonGloss, $removedOsisIDs))"/>
    <!-- SWORD uses the aggregated glossary, so forward duplicate
    entries to the aggregated entry -->
    <variable name="osisRef1" select="replace($osisRef0, '\.dup\d+', '')"/>
    <!-- Remove refs to !toc targets, which are not supported for SWORD -->
    <variable name="osisRef2" select="normalize-space(replace($osisRef1, '\S+!toc', ''))"/>
    <!-- Trim any remaining multi target refs -->
    <if test="matches($osisRef2, ' .*$')">
      <call-template name="Warn">
<with-param name="msg">Removing secondary targets of osisRef="<value-of select="$osisRef2"/>"</with-param>
      </call-template>
    </if>
    <variable name="osisRef3" select="replace($osisRef2, ' .*$', '')"/>
    <!-- Insure SWORD Scripture ranges are one chapter or less, by keeping only the initial verse of multi-chapter ranges. -->
    <variable name="isMultiChapter" select="contains($osisRef3, '-') and
        not(matches($osisRef3, '^([^:]+:)?([^\.]+\.\d+)\.(\d+)\-(\2)\.(\d+)$'))"/>
    <if test="$isMultiChapter">
      <call-template name="Warn">
<with-param name="msg">Only first verse of multi-chapter reference will be kept: osisRef="<value-of select="tokenize($osisRef3, '-')[1]"/>"</with-param>
<with-param name="exp">Some SWORD front-ends like xulsword cannot handle multi-chapter reference ranges.</with-param>
      </call-template>
    </if>
    <attribute name="osisRef" select="if ($isMultiChapter)
                                      then tokenize($osisRef3, '-')[1]
                                      else $osisRef3"/>
    <!-- Keep the full Scripture reference of GenBook links that are shortened
    above, for use by chapterScopes.pm, which then removes this attribute. -->
    <if test="$isGenBook and parent::reference and
              ($isMultiChapter or $osisRef3 != $osisRef2)">
      <attribute name="annotateRef" select="$osisRef2"/>
    </if>
  </template>

  <!-- Cancel this conversion template and handle @osisRef in this stylesheet -->
  <template mode="conversion" match="@osisRef"><copy/></template>

  <!-- Prefix 2 dashes to $uiIntroduction keyword, and one dash to
  $uiDictionary keyword, and update all osisRefs argetting them. This will put
  these two keywords at the top of the SWORD DICT module. -->
  <template mode="dashPrefix" match="seg[@type='keyword']">
    <variable name="text1">
      <choose>
        <when test="self::seg[normalize-space(text()) and text() = $reftext]">
          <value-of select="
              concat(
                if (
                    text() =
                    oc:decodeOsisRef(tokenize($REF_introductionINT, ':')[2])
                  )
                  then '--'
                  else '-',
                ' ',
                text()
              )"/>
        </when>
        <otherwise><value-of select="text()"/></otherwise>
      </choose>
    </variable>

    <!-- Implement a harmless work around for xulsword which doesn't handle ':'
    in keyword values, by replacing ':' in non TOC osisRef values with '-'.  -->
    <variable name="text" select="replace($text1, ':', '-')"/>
    <if test="$text != $text1">
      <call-template name="Note">
<with-param name="msg">The xulsword front-end does not allow ':' in keywords. Changing '<value-of select="$text1"/>' to '<value-of select="$text"/>'</with-param>
      </call-template>
    </if>

    <copy>
      <apply-templates mode="dashPrefix" select="@*"/>
      <attribute name="osisID" select="oc:encodeOsisRef($text)"/>
      <value-of select="$text"/>
    </copy>
  </template>

  <!-- SWORD DICT references can only target keyword IDs, but DICT_TOP is a
  milestone, so redirect references to DICT_TOP to the top NAVMENU keyword. -->
  <template mode="dashPrefix" match="@osisRef">
    <choose>
      <when test=". = concat($DICTMOD, ':DICT_TOP')">
        <attribute name="osisRef" select="
            me:dashPrefix(
              if ($INT_feature) then $REF_introductionINT else $REF_dictionary
            )"/>
      </when>
      <otherwise>
        <attribute name="osisRef" select="me:dashPrefix(.)"/>
      </otherwise>
    </choose>
  </template>

  <function name="me:dashPrefix" as="xs:string">
    <param name="osisRef" as="xs:string"/>

    <variable name="osisRef1" select="
        if (oc:ref($osisRef) and $osisRef = ($REF_introductionINT, $REF_dictionary))
        then concat(
          $DICTMOD, ':',
          if ($osisRef = $REF_introductionINT) then '_45__45__32_' else '_45__32_',
          tokenize($osisRef, ':')[2])
        else $osisRef"/>
    <!-- Implement a harmless work around for xulsword which doesn't handle ':'
    in keyword values, by replacing ':' in non TOC osisRef values with '-'.  -->
    <variable name="osisRef2" select="
        concat(
          tokenize($osisRef1, ':')[1],
          ':',
          oc:encodeOsisRef(
              replace(oc:decodeOsisRef(tokenize($osisRef1, ':')[2]), ':', '-')
            )
        )"/>
    <value-of select="
        if (
          tokenize($osisRef1, ':')[1] = $DICTMOD and
          not(contains($osisRef1, '!'))
        )
        then $osisRef2
        else $osisRef1"/>
  </function>

</stylesheet>
