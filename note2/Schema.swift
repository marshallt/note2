//
//  SchemaParser.swift
//  note2
//
//  Created by Marshall Thames on 10/26/25.
//

import Foundation
import Yams

// MARK: - Schema Models

/// Represents the complete schema definition
struct Schema: Codable {
    let entities: [String: EntityDefinition]
}

/// Defines an entity type in the knowledge graph
struct EntityDefinition: Codable {
    let displayName: String?
    let description: String?
    let properties: [PropertyDefinition]
    let relationships: [RelationshipDefinition]?
    
    enum CodingKeys: String, CodingKey {
        case displayName = "display_name"
        case description
        case properties
        case relationships
    }
}

/// Defines a property on an entity
struct PropertyDefinition: Codable {
    let name: String
    let type: PropertyType
    let required: Bool
    let defaultValue: String?
    let validation: ValidationRules?
    let ui: UIMetadata
    
    enum CodingKeys: String, CodingKey {
        case name
        case type
        case required
        case defaultValue = "default_value"
        case validation
        case ui
    }
}

/// Property data types
enum PropertyType: String, Codable {
    case string
    case integer
    case float
    case boolean
    case date
    case datetime
    case url
    case email
    case enumeration
    case reference
}

/// Validation rules for properties
struct ValidationRules: Codable {
    let minLength: Int?
    let maxLength: Int?
    let minValue: Double?
    let maxValue: Double?
    let pattern: String?
    let enumValues: [String]?
    let customRule: String?
    
    enum CodingKeys: String, CodingKey {
        case minLength = "min_length"
        case maxLength = "max_length"
        case minValue = "min_value"
        case maxValue = "max_value"
        case pattern
        case enumValues = "enum_values"
        case customRule = "custom_rule"
    }
}

/// UI rendering metadata
struct UIMetadata: Codable {
    let label: String
    let placeholder: String?
    let helpText: String?
    let inputType: InputType
    let section: String?
    let order: Int?
    
    enum CodingKeys: String, CodingKey {
        case label
        case placeholder
        case helpText = "help_text"
        case inputType = "input_type"
        case section
        case order
    }
}

/// UI input component types
enum InputType: String, Codable {
    case textField = "text_field"
    case textEditor = "text_editor"
    case numberField = "number_field"
    case stepper
    case toggle
    case datePicker = "date_picker"
    case picker
    case slider
    case secureField = "secure_field"
}

/// Defines a relationship between entities
struct RelationshipDefinition: Codable {
    let name: String
    let type: String
    let target: String
    let cardinality: Cardinality
    let inverse: String?
    let required: Bool
    
    enum CodingKeys: String, CodingKey {
        case name
        case type
        case target
        case cardinality
        case inverse
        case required
    }
}

/// Relationship cardinality
enum Cardinality: String, Codable {
    case oneToOne = "one_to_one"
    case oneToMany = "one_to_many"
    case manyToOne = "many_to_one"
    case manyToMany = "many_to_many"
}

// MARK: - Schema Parser

class SchemaParser {
    
    enum SchemaError: Error, LocalizedError {
        case fileNotFound(String)
        case invalidYAML(String)
        case decodingError(String)
        case validationError(String)
        
        var errorDescription: String? {
            switch self {
            case .fileNotFound(let path):
                return "Schema file not found at path: \(path)"
            case .invalidYAML(let message):
                return "Invalid YAML format: \(message)"
            case .decodingError(let message):
                return "Failed to decode schema: \(message)"
            case .validationError(let message):
                return "Schema validation failed: \(message)"
            }
        }
    }
    
    /// Parse a YAML schema from a file path
    func parseFromFile(_ path: String) throws -> Schema {
        guard let yamlString = try? String(contentsOfFile: path, encoding: .utf8) else {
            throw SchemaError.fileNotFound(path)
        }
        return try parseFromString(yamlString)
    }
    
    /// Parse a YAML schema from a string
    func parseFromString(_ yamlString: String) throws -> Schema {
        let decoder = YAMLDecoder()
        
        do {
            let schema = try decoder.decode(Schema.self, from: yamlString)
            try validateSchema(schema)
            return schema
        } catch let error as DecodingError {
            throw SchemaError.decodingError(error.localizedDescription)
        } catch let error as SchemaError {
            throw error
        } catch {
            throw SchemaError.invalidYAML(error.localizedDescription)
        }
    }
    
    /// Validate the parsed schema for consistency
    private func validateSchema(_ schema: Schema) throws {
        // Check for duplicate property names within entities
        for (entityName, entity) in schema.entities {
            let propertyNames = entity.properties.map { $0.name }
            let uniqueNames = Set(propertyNames)
            if propertyNames.count != uniqueNames.count {
                throw SchemaError.validationError("Duplicate property names in entity '\(entityName)'")
            }
            
            // Validate relationship targets exist
            if let relationships = entity.relationships {
                for relationship in relationships {
                    if schema.entities[relationship.target] == nil {
                        throw SchemaError.validationError(
                            "Relationship '\(relationship.name)' in entity '\(entityName)' references unknown target '\(relationship.target)'"
                        )
                    }
                }
            }
            
            // Validate reference type properties have validation with enum_values
            for property in entity.properties {
                if property.type == .reference {
                    if property.validation?.enumValues == nil {
                        throw SchemaError.validationError(
                            "Property '\(property.name)' in entity '\(entityName)' has type 'reference' but no enum_values in validation"
                        )
                    }
                }
                
                if property.type == .enumeration {
                    if property.validation?.enumValues == nil || property.validation?.enumValues?.isEmpty == true {
                        throw SchemaError.validationError(
                            "Property '\(property.name)' in entity '\(entityName)' has type 'enumeration' but no enum_values in validation"
                        )
                    }
                }
            }
        }
    }
    
    /// Get a specific entity definition by name
    func getEntity(_ name: String, from schema: Schema) -> EntityDefinition? {
        return schema.entities[name]
    }
    
    /// Get all entity names
    func getAllEntityNames(from schema: Schema) -> [String] {
        return Array(schema.entities.keys).sorted()
    }
    
    /// Get properties for an entity, sorted by order if specified
    func getSortedProperties(for entity: EntityDefinition) -> [PropertyDefinition] {
        return entity.properties.sorted { prop1, prop2 in
            let order1 = prop1.ui.order ?? Int.max
            let order2 = prop2.ui.order ?? Int.max
            return order1 < order2
        }
    }
    
    /// Group properties by section
    func groupPropertiesBySection(for entity: EntityDefinition) -> [String: [PropertyDefinition]] {
        var grouped: [String: [PropertyDefinition]] = [:]
        
        for property in entity.properties {
            let section = property.ui.section ?? "General"
            if grouped[section] == nil {
                grouped[section] = []
            }
            grouped[section]?.append(property)
        }
        
        // Sort properties within each section
        for (section, properties) in grouped {
            grouped[section] = properties.sorted { prop1, prop2 in
                let order1 = prop1.ui.order ?? Int.max
                let order2 = prop2.ui.order ?? Int.max
                return order1 < order2
            }
        }
        
        return grouped
    }
}

// MARK: - Property Validator

class PropertyValidator {
    
    func validate(value: Any?, for property: PropertyDefinition) -> ValidationResult {
        // Check required
        if property.required && value == nil {
            return .invalid("\(property.ui.label) is required")
        }
        
        guard let value = value else {
            return .valid // Optional field with no value
        }
        
        // Type-specific validation
        switch property.type {
        case .string:
            return validateString(value, rules: property.validation, label: property.ui.label)
        case .integer:
            return validateInteger(value, rules: property.validation, label: property.ui.label)
        case .float:
            return validateFloat(value, rules: property.validation, label: property.ui.label)
        case .email:
            return validateEmail(value, label: property.ui.label)
        case .url:
            return validateURL(value, label: property.ui.label)
        case .enumeration:
            return validateEnum(value, rules: property.validation, label: property.ui.label)
        default:
            return .valid
        }
    }
    
    private func validateString(_ value: Any, rules: ValidationRules?, label: String) -> ValidationResult {
        guard let stringValue = value as? String else {
            return .invalid("\(label) must be a string")
        }
        
        if let minLength = rules?.minLength, stringValue.count < minLength {
            return .invalid("\(label) must be at least \(minLength) characters")
        }
        
        if let maxLength = rules?.maxLength, stringValue.count > maxLength {
            return .invalid("\(label) must be at most \(maxLength) characters")
        }
        
        if let pattern = rules?.pattern {
            let regex = try? NSRegularExpression(pattern: pattern)
            let range = NSRange(stringValue.startIndex..., in: stringValue)
            if regex?.firstMatch(in: stringValue, range: range) == nil {
                return .invalid("\(label) has invalid format")
            }
        }
        
        return .valid
    }
    
    private func validateInteger(_ value: Any, rules: ValidationRules?, label: String) -> ValidationResult {
        guard let intValue = value as? Int else {
            return .invalid("\(label) must be an integer")
        }
        
        if let minValue = rules?.minValue, Double(intValue) < minValue {
            return .invalid("\(label) must be at least \(Int(minValue))")
        }
        
        if let maxValue = rules?.maxValue, Double(intValue) > maxValue {
            return .invalid("\(label) must be at most \(Int(maxValue))")
        }
        
        return .valid
    }
    
    private func validateFloat(_ value: Any, rules: ValidationRules?, label: String) -> ValidationResult {
        guard let floatValue = value as? Double else {
            return .invalid("\(label) must be a number")
        }
        
        if let minValue = rules?.minValue, floatValue < minValue {
            return .invalid("\(label) must be at least \(minValue)")
        }
        
        if let maxValue = rules?.maxValue, floatValue > maxValue {
            return .invalid("\(label) must be at most \(maxValue)")
        }
        
        return .valid
    }
    
    private func validateEmail(_ value: Any, label: String) -> ValidationResult {
        guard let email = value as? String else {
            return .invalid("\(label) must be a string")
        }
        
        let emailRegex = "^[A-Z0-9._%+-]+@[A-Z0-9.-]+\\.[A-Z]{2,}$"
        let emailPredicate = NSPredicate(format: "SELF MATCHES[c] %@", emailRegex)
        
        if !emailPredicate.evaluate(with: email) {
            return .invalid("\(label) must be a valid email address")
        }
        
        return .valid
    }
    
    private func validateURL(_ value: Any, label: String) -> ValidationResult {
        guard let urlString = value as? String else {
            return .invalid("\(label) must be a string")
        }
        
        if URL(string: urlString) == nil {
            return .invalid("\(label) must be a valid URL")
        }
        
        return .valid
    }
    
    private func validateEnum(_ value: Any, rules: ValidationRules?, label: String) -> ValidationResult {
        guard let stringValue = value as? String else {
            return .invalid("\(label) must be a string")
        }
        
        guard let enumValues = rules?.enumValues else {
            return .invalid("\(label) has no valid options defined")
        }
        
        if !enumValues.contains(stringValue) {
            return .invalid("\(label) must be one of: \(enumValues.joined(separator: ", "))")
        }
        
        return .valid
    }
}

enum ValidationResult {
    case valid
    case invalid(String)
    
    var isValid: Bool {
        if case .valid = self {
            return true
        }
        return false
    }
    
    var errorMessage: String? {
        if case .invalid(let message) = self {
            return message
        }
        return nil
    }
}
