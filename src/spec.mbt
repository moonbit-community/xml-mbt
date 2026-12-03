// Copyright 2025 International Digital Economy Academy
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

///|
/// XML Parser Specification
/// Inspired by quick-xml (https://github.com/tafia/quick-xml)
///
/// This module provides a pull parser over a fully buffered XML document.
/// Users read events one at a time, similar to StAX in Java.

// ============================================================================
// Reader API (Pull Parser)
// ============================================================================

///|
/// A position in the original XML source.
/// `offset` is a zero-indexed UTF-16 code-unit offset suitable for slicing the
/// original MoonBit `String`; `line` and `column` are one-indexed and count
/// Unicode characters.
#derive(Debug, Eq)
pub struct SourcePosition {
  offset : Int32
  line : Int32
  column : Int32
}

///|
/// A half-open range `[start, end)` in the original XML source.
#derive(Debug, Eq)
pub struct SourceSpan {
  start : SourcePosition
  end : SourcePosition
}

///|
/// A parsed attribute together with its authored source ranges.
/// `value_span` excludes the surrounding quote characters.
/// Defaulted attributes refer to their definitions in the internal DTD subset.
#derive(Debug, Eq)
pub struct XmlAttribute {
  name : String
  value : String
  span : SourceSpan
  name_span : SourceSpan
  value_span : SourceSpan
}

///|
/// An XML event together with its authored source range.
#derive(Eq)
pub struct Event {
  kind : EventKind
  span : SourceSpan
}

///|
/// An XML parsing error paired with its relevant authored source range.
/// Syntax errors normally cover input consumed while detecting the failure;
/// an unclosed-element error covers the unmatched opening tag.
#derive(Debug, Eq)
pub(all) suberror XmlError {
  At(error~ : XmlErrorKind, span~ : SourceSpan)
}

///|
/// A pull XML reader over a fully buffered document
pub struct Reader {
  input : Array[Char]
  mut pos : Int32
  mut offset : Int32
  mut line : Int32
  mut column : Int32
  entities : Map[String, String] // Custom entities from DTD
  entity_expansion_remaining : Ref[Int32] // Shared document-wide entity output budget
  entity_stack : Array[String] // Active entities, shared by replacement readers
  namespace_aware : Bool // Enforce NCNames for PI, entity and notation names
  attr_types : Map[String, String] // Attribute types from ATTLIST (key: "elem:attr", value: type)
  default_attributes : Map[String, Array[XmlAttribute]] // Defaults from the internal DTD subset
  tag_stack : Array[(String, SourceSpan)] // Open element names and authored start-tag spans
  mut seen_root : Bool // Whether we've seen the root element
  mut seen_doctype : Bool // Whether a DOCTYPE declaration appeared in the prolog
  mut root_closed : Bool // Whether the root element has been closed
  mut seen_content : Bool // Whether any content has been parsed (for XML decl position check)
  mut just_saw_decl : Bool // Skip whitespace after XML declaration (lxml behavior)
  pending_events : Array[Event] // Current batch of pending events
  mut pending_index : Int32 // Next event in the batch
  internal_subset_events : Array[Event] // PIs/comments from internal subset (emit after prolog whitespace)
  mut just_saw_doctype : Bool // Track if we just returned DocType to handle internal subset events
  in_entity_content : Bool // Internal replacement text already has normalized literal line endings
  mut in_reference : Bool // Reference syntax does not count as expanded output
  mut xml_version : String? // Document version from the XML declaration
}

///|
/// Create a new reader from a string
#declaration_only
pub fn Reader::from_string(input : String) -> Reader {
  ...
}

///|
/// Read the next XML event
#declaration_only
pub fn Reader::read_event(self : Reader) -> Event raise XmlError {
  ...
}

///|
/// Check if the reader has reached the end
#declaration_only
pub fn Reader::is_eof(self : Reader) -> Bool {
  ...
}

///|
/// Get current line number (1-indexed)
#declaration_only
pub fn Reader::line(self : Reader) -> Int32 {
  ...
}

///|
/// Get current column number (1-indexed)
#declaration_only
pub fn Reader::column(self : Reader) -> Int32 {
  ...
}

///|
/// Read all events until EOF (inclusive) as an Array.
/// Includes the final Eof event in the result.
/// Raises XmlError if parsing fails.
#declaration_only
pub fn Reader::read_events_until_eof(
  self : Reader,
) -> Array[Event] raise XmlError {
  ...
}

// ============================================================================
// Namespace-aware Reader API
// ============================================================================

///|
/// An XML qualified name resolved against the namespace declarations in scope.
#derive(Debug, Eq)
pub struct XmlName {
  qualified_name : String
  prefix : String?
  local_name : String
  namespace_uri : String?
}

///|
/// A namespace declaration from an element start tag.
/// `None` denotes the default namespace declaration.
#derive(Debug, Eq)
pub struct NamespaceDeclaration {
  prefix : String?
  namespace_uri : String
  span : SourceSpan
  name_span : SourceSpan
  value_span : SourceSpan
}

///|
/// An XML attribute with a namespace-resolved name.
#derive(Debug, Eq)
pub struct NamespaceAttribute {
  name : XmlName
  value : String
  span : SourceSpan
  name_span : SourceSpan
  value_span : SourceSpan
}

///|
/// An XML element with namespace-resolved element and attribute names.
/// Namespace declarations are exposed separately and are not normal attributes.
#derive(Debug, Eq)
pub struct NamespaceElement {
  name : XmlName
  attributes : Array[NamespaceAttribute]
  namespace_declarations : Array[NamespaceDeclaration]
}

///|
/// The semantic kind of a namespace-aware XML event.
#derive(Debug, Eq)
pub(all) enum NamespaceEventKind {
  Start(NamespaceElement)
  End(XmlName)
  Empty(NamespaceElement)
  Text(String)
  CData(String)
  Comment(String)
  PI(target~ : String, data~ : String)
  Decl(version~ : String, encoding~ : String?, standalone~ : String?)
  DocType(String)
  Eof
}

///|
/// A namespace-aware XML event with its authored source range.
#derive(Debug, Eq)
pub struct NamespaceEvent {
  kind : NamespaceEventKind
  span : SourceSpan
}

///|
/// A namespace-aware adapter over the raw XML `Reader` event stream.
pub struct NamespaceReader {
  reader : Reader
  scope : Map[String, String]
  scopes : Array[Array[(String, String?)]] // Bindings to restore after each element
}

///|
/// Create a namespace-aware reader from a string.
#declaration_only
pub fn NamespaceReader::from_string(input : String) -> NamespaceReader {
  ...
}

///|
/// Check whether the underlying reader has consumed its input.
#declaration_only
pub fn NamespaceReader::is_eof(self : NamespaceReader) -> Bool {
  ...
}

///|
/// Get the current one-indexed line number.
#declaration_only
pub fn NamespaceReader::line(self : NamespaceReader) -> Int32 {
  ...
}

///|
/// Get the current one-indexed column number.
#declaration_only
pub fn NamespaceReader::column(self : NamespaceReader) -> Int32 {
  ...
}

///|
/// Read the next namespace-aware XML event.
#declaration_only
pub fn NamespaceReader::read_event(
  self : NamespaceReader,
) -> NamespaceEvent raise XmlError {
  ...
}

///|
/// Read all namespace-aware events through the final `Eof` event.
#declaration_only
pub fn NamespaceReader::read_events_until_eof(
  self : NamespaceReader,
) -> Array[NamespaceEvent] raise XmlError {
  ...
}

// ============================================================================
// Writer API
// ============================================================================

///|
/// An error raised when Writer would produce an invalid XML document.
#derive(Debug, Eq)
pub(all) suberror WriterError {
  InvalidName(String)
  InvalidContent(String)
  InvalidStructure(String)
  InvalidDeclaration(String)
}

///|
/// An XML writer for generating XML output
pub struct Writer {
  buffer : StringBuilder
  element_stack : Array[String]
  mut seen_root : Bool
  mut wrote_anything : Bool
  mut doctype_root : String?
}

///|
/// Create a new writer
#declaration_only
pub fn Writer::new() -> Writer {
  ...
}

///|
/// Write an XML event
#declaration_only
pub fn Writer::write_event(
  self : Writer,
  event : Event,
) -> Unit raise WriterError {
  ...
}

///|
/// Write a start element
#declaration_only
pub fn Writer::start_element(
  self : Writer,
  name : String,
  attributes : Array[(String, String)],
) -> Unit raise WriterError {
  ...
}

///|
/// Write an end element
#declaration_only
pub fn Writer::end_element(
  self : Writer,
  name : String,
) -> Unit raise WriterError {
  ...
}

///|
/// Write a self-closing element
#declaration_only
pub fn Writer::empty_element(
  self : Writer,
  name : String,
  attributes : Array[(String, String)],
) -> Unit raise WriterError {
  ...
}

///|
/// Write text content (escaped)
#declaration_only
pub fn Writer::text(self : Writer, content : String) -> Unit raise WriterError {
  ...
}

///|
/// Write CDATA section
#declaration_only
pub fn Writer::cdata(self : Writer, content : String) -> Unit raise WriterError {
  ...
}

///|
/// Write a comment
#declaration_only
pub fn Writer::comment(
  self : Writer,
  content : String,
) -> Unit raise WriterError {
  ...
}

///|
/// Get the generated XML string
#declaration_only
pub fn Writer::to_string(self : Writer) -> String raise WriterError {
  ...
}

// ============================================================================
// Convenience Functions
// ============================================================================

///|
/// Escape special XML characters in text
#declaration_only
pub fn escape(text : String) -> String {
  ...
}

///|
/// Unescape XML entities (&lt; &gt; &amp; &quot; &apos;)
#declaration_only
pub fn unescape(text : String) -> String raise XmlErrorKind {
  ...
}

///|
pub extend Event with Eq::{not_equal, equal}

///|
pub extend NamespaceAttribute with Debug::{to_repr}

///|
pub extend NamespaceAttribute with Eq::{not_equal, equal}

///|
pub extend NamespaceDeclaration with Debug::{to_repr}

///|
pub extend NamespaceDeclaration with Eq::{not_equal, equal}

///|
pub extend NamespaceElement with Debug::{to_repr}

///|
pub extend NamespaceElement with Eq::{not_equal, equal}

///|
pub extend NamespaceEvent with Debug::{to_repr}

///|
pub extend NamespaceEvent with Eq::{not_equal, equal}

///|
pub extend NamespaceEventKind with Debug::{to_repr}

///|
pub extend NamespaceEventKind with Eq::{not_equal, equal}

///|
pub extend SourcePosition with Debug::{to_repr}

///|
pub extend SourcePosition with Eq::{not_equal, equal}

///|
pub extend SourceSpan with Debug::{to_repr}

///|
pub extend SourceSpan with Eq::{not_equal, equal}

///|
pub extend WriterError with Debug::{to_repr}

///|
pub extend WriterError with Eq::{not_equal, equal}

///|
pub extend XmlAttribute with Debug::{to_repr}

///|
pub extend XmlAttribute with Eq::{not_equal, equal}

///|
pub extend XmlError with Debug::{to_repr}

///|
pub extend XmlError with Eq::{not_equal, equal}

///|
pub extend XmlName with Debug::{to_repr}

///|
pub extend XmlName with Eq::{not_equal, equal}
