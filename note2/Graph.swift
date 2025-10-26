import Foundation
import Yams

// MARK: - Relationship Model

/// Represents a relationship between two entities
struct Relationship {
    let id: String  // Unique identifier for this relationship instance
    let type: String  // Type of relationship (e.g., "knows", "worksFor")
    let fromEntityId: String
    let toEntityId: String
    let properties: [String: Any]  // Optional relationship properties
    
    init(id: String? = nil, type: String, from: String, to: String, properties: [String: Any] = [:]) {
        self.id = id ?? "\(from)_\(type)_\(to)_\(UUID().uuidString.prefix(8))"
        self.type = type
        self.fromEntityId = from
        self.toEntityId = to
        self.properties = properties
    }
}

// MARK: - Entity Instance Models

/// Represents an actual entity instance (not the schema definition)
struct EntityInstance {
    let id: String
    let entityType: String
    var properties: [String: Any]
    
    init(id: String, entityType: String, properties: [String: Any] = [:]) {
        self.id = id
        self.entityType = entityType
        self.properties = properties
    }
}

// MARK: - Knowledge Graph

/// A unified knowledge graph containing all entities and their relationships
class KnowledgeGraph {
    // Entity storage
    private var entities: [String: EntityInstance] = [:]
    private var entitiesByType: [String: Set<String>] = [:]
    
    // Relationship storage
    private var relationships: [String: Relationship] = [:]
    private var outgoingRelationships: [String: Set<String>] = [:]  // entityId -> relationship IDs
    private var incomingRelationships: [String: Set<String>] = [:]  // entityId -> relationship IDs
    private var relationshipsByType: [String: Set<String>] = [:]    // relationship type -> relationship IDs
    
    private let schema: Schema
    
    init(schema: Schema) {
        self.schema = schema
    }
    
    // MARK: - Entity Management
    
    /// Add an entity to the graph
    func addEntity(_ entity: EntityInstance) {
        entities[entity.id] = entity
        
        // Index by type
        if entitiesByType[entity.entityType] == nil {
            entitiesByType[entity.entityType] = Set()
        }
        entitiesByType[entity.entityType]?.insert(entity.id)
    }
    
    /// Get entity by ID
    func getEntity(byId id: String) -> EntityInstance? {
        return entities[id]
    }
    
    /// Get all entities of a specific type
    func getEntities(ofType type: String) -> [EntityInstance] {
        guard let ids = entitiesByType[type] else { return [] }
        return ids.compactMap { entities[$0] }
    }
    
    /// Get all entity types in the graph
    func getAllEntityTypes() -> [String] {
        return Array(entitiesByType.keys).sorted()
    }
    
    /// Get all entities
    func getAllEntities() -> [EntityInstance] {
        return Array(entities.values)
    }
    
    /// Get count of entities by type
    func getEntityCount(ofType type: String) -> Int {
        return entitiesByType[type]?.count ?? 0
    }
    
    /// Get total entity count
    var totalEntityCount: Int {
        return entities.count
    }
    
    // MARK: - Relationship Management
    
    /// Add a relationship to the graph
    func addRelationship(_ relationship: Relationship) {
        relationships[relationship.id] = relationship
        
        // Index outgoing (from entity)
        if outgoingRelationships[relationship.fromEntityId] == nil {
            outgoingRelationships[relationship.fromEntityId] = Set()
        }
        outgoingRelationships[relationship.fromEntityId]?.insert(relationship.id)
        
        // Index incoming (to entity)
        if incomingRelationships[relationship.toEntityId] == nil {
            incomingRelationships[relationship.toEntityId] = Set()
        }
        incomingRelationships[relationship.toEntityId]?.insert(relationship.id)
        
        // Index by type
        if relationshipsByType[relationship.type] == nil {
            relationshipsByType[relationship.type] = Set()
        }
        relationshipsByType[relationship.type]?.insert(relationship.id)
    }
    
    /// Get a specific relationship by ID
    func getRelationship(byId id: String) -> Relationship? {
        return relationships[id]
    }
    
    /// Get all relationships of a specific type
    func getRelationships(ofType type: String) -> [Relationship] {
        guard let ids = relationshipsByType[type] else { return [] }
        return ids.compactMap { relationships[$0] }
    }
    
    /// Get all relationship types in the graph
    func getAllRelationshipTypes() -> [String] {
        return Array(relationshipsByType.keys).sorted()
    }
    
    /// Get total relationship count
    var totalRelationshipCount: Int {
        return relationships.count
    }
    
    /// Get count of relationships by type
    func getRelationshipCount(ofType type: String) -> Int {
        return relationshipsByType[type]?.count ?? 0
    }
    
    // MARK: - Relationship Queries
    
    /// Get all outgoing relationships from an entity (optionally filtered by type)
    func getOutgoingRelationships(from entityId: String, ofType type: String? = nil) -> [Relationship] {
        guard let relIds = outgoingRelationships[entityId] else { return [] }
        
        var results = relIds.compactMap { relationships[$0] }
        
        if let type = type {
            results = results.filter { $0.type == type }
        }
        
        return results
    }
    
    /// Get all incoming relationships to an entity (optionally filtered by type)
    func getIncomingRelationships(to entityId: String, ofType type: String? = nil) -> [Relationship] {
        guard let relIds = incomingRelationships[entityId] else { return [] }
        
        var results = relIds.compactMap { relationships[$0] }
        
        if let type = type {
            results = results.filter { $0.type == type }
        }
        
        return results
    }
    
    /// Get all relationships (incoming and outgoing) for an entity
    func getAllRelationships(for entityId: String, ofType type: String? = nil) -> [Relationship] {
        let outgoing = getOutgoingRelationships(from: entityId, ofType: type)
        let incoming = getIncomingRelationships(to: entityId, ofType: type)
        return outgoing + incoming
    }
    
    /// Get entities related to a given entity (following outgoing relationships)
    func getRelatedEntities(from entityId: String, relationshipType: String? = nil) -> [EntityInstance] {
        let rels = getOutgoingRelationships(from: entityId, ofType: relationshipType)
        return rels.compactMap { entities[$0.toEntityId] }
    }
    
    /// Get entities that relate to a given entity (following incoming relationships)
    func getRelatingEntities(to entityId: String, relationshipType: String? = nil) -> [EntityInstance] {
        let rels = getIncomingRelationships(to: entityId, ofType: relationshipType)
        return rels.compactMap { entities[$0.fromEntityId] }
    }
    
    /// Find all relationships between two entities
    func getRelationships(from fromId: String, to toId: String, ofType type: String? = nil) -> [Relationship] {
        let outgoing = getOutgoingRelationships(from: fromId, ofType: type)
        return outgoing.filter { $0.toEntityId == toId }
    }
    
    /// Check if a relationship exists between two entities
    func hasRelationship(from fromId: String, to toId: String, ofType type: String? = nil) -> Bool {
        return !getRelationships(from: fromId, to: toId, ofType: type).isEmpty
    }
    
    // MARK: - Entity Queries
    
    /// Query entities by property value
    func query(entityType: String? = nil, propertyName: String, propertyValue: Any) -> [EntityInstance] {
        let searchSet: [EntityInstance]
        
        // Filter by type if specified
        if let type = entityType, let ids = entitiesByType[type] {
            searchSet = ids.compactMap { entities[$0] }
        } else {
            searchSet = Array(entities.values)
        }
        
        return searchSet.filter { entity in
            guard let value = entity.properties[propertyName] else { return false }
            return String(describing: value) == String(describing: propertyValue)
        }
    }
    
    // MARK: - Statistics
    
    /// Get relationship statistics grouped by type
    func getRelationshipStats() -> [String: Int] {
        var stats: [String: Int] = [:]
        for (type, ids) in relationshipsByType {
            stats[type] = ids.count
        }
        return stats
    }
    
    /// Get the schema
    func getSchema() -> Schema {
        return schema
    }
    
    // MARK: - Graph Analysis
    
    /// Get the degree (number of connections) for an entity
    func getDegree(of entityId: String) -> (incoming: Int, outgoing: Int, total: Int) {
        let incomingCount = incomingRelationships[entityId]?.count ?? 0
        let outgoingCount = outgoingRelationships[entityId]?.count ?? 0
        return (incomingCount, outgoingCount, incomingCount + outgoingCount)
    }
    
    /// Find entities with the most connections
    func getMostConnectedEntities(limit: Int = 10) -> [(EntityInstance, Int)] {
        var entityDegrees: [(EntityInstance, Int)] = []
        
        for entity in entities.values {
            let degree = getDegree(of: entity.id).total
            entityDegrees.append((entity, degree))
        }
        
        return entityDegrees.sorted { $0.1 > $1.1 }.prefix(limit).map { $0 }
    }
    
    /// Find all paths between two entities (simple BFS, non-recursive)
    func findPath(from startId: String, to endId: String, maxDepth: Int = 5) -> [[Relationship]]? {
        guard entities[startId] != nil, entities[endId] != nil else { return nil }
        
        var queue: [([Relationship], String)] = [([], startId)]
        var visited = Set<String>()
        visited.insert(startId)
        
        while !queue.isEmpty {
            let (path, currentId) = queue.removeFirst()
            
            if path.count >= maxDepth {
                continue
            }
            
            let outgoing = getOutgoingRelationships(from: currentId)
            
            for rel in outgoing {
                if rel.toEntityId == endId {
                    return [path + [rel]]
                }
                
                if !visited.contains(rel.toEntityId) {
                    visited.insert(rel.toEntityId)
                    queue.append((path + [rel], rel.toEntityId))
                }
            }
        }
        
        return nil
    }
}

// Helper to handle Any in Codable
struct AnyCodable: Codable {
    let value: Any
    
    init(_ value: Any) {
        self.value = value
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        
        if let bool = try? container.decode(Bool.self) {
            value = bool
        } else if let int = try? container.decode(Int.self) {
            value = int
        } else if let double = try? container.decode(Double.self) {
            value = double
        } else if let string = try? container.decode(String.self) {
            value = string
        } else if let array = try? container.decode([AnyCodable].self) {
            value = array.map { $0.value }
        } else if let dict = try? container.decode([String: AnyCodable].self) {
            value = dict.mapValues { $0.value }
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unsupported type")
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        
        switch value {
        case let bool as Bool:
            try container.encode(bool)
        case let int as Int:
            try container.encode(int)
        case let double as Double:
            try container.encode(double)
        case let string as String:
            try container.encode(string)
        case let array as [Any]:
            try container.encode(array.map { AnyCodable($0) })
        case let dict as [String: Any]:
            try container.encode(dict.mapValues { AnyCodable($0) })
        default:
            throw EncodingError.invalidValue(value, EncodingError.Context(
                codingPath: container.codingPath,
                debugDescription: "Unsupported type"
            ))
        }
    }
}

// MARK: - Data Loader

class DataLoader {
    
    enum DataError: Error, LocalizedError {
        case fileNotFound(String)
        case invalidData(String)
        case validationError(String)
        case unknownEntityType(String)
        
        var errorDescription: String? {
            switch self {
            case .fileNotFound(let path):
                return "Data file not found: \(path)"
            case .invalidData(let message):
                return "Invalid data format: \(message)"
            case .validationError(let message):
                return "Data validation failed: \(message)"
            case .unknownEntityType(let type):
                return "Unknown entity type: \(type)"
            }
        }
    }
    
    private let schema: Schema
    private let validator: PropertyValidator
    
    init(schema: Schema) {
        self.schema = schema
        self.validator = PropertyValidator()
    }
    
    /// Load data from a YAML file into a knowledge graph
    func loadFromFile(_ path: String) throws -> KnowledgeGraph {
        guard let yamlString = try? String(contentsOfFile: path, encoding: .utf8) else {
            throw DataError.fileNotFound(path)
        }
        return try loadFromString(yamlString)
    }
    
    /// Load data from a YAML string into a knowledge graph
    func loadFromString(_ yamlString: String) throws -> KnowledgeGraph {
        // Parse YAML into generic dictionary structure
        guard let yamlData = try? Yams.load(yaml: yamlString) as? [String: Any] else {
            throw DataError.invalidData("Could not parse YAML")
        }
        
        let graph = KnowledgeGraph(schema: schema)
        
        // Get all entity type names from schema
        let entityTypes = schema.entities.keys
        
        // Temporary storage for relationships to add after all entities are loaded
        var pendingRelationships: [(fromId: String, type: String, targets: [String])] = []
        
        // Phase 1: Load all entities
        for (key, value) in yamlData {
            // Skip metadata and non-entity keys
            if key == "metadata" {
                continue
            }
            
            // Try to match this key to an entity type (case-insensitive, plural-aware)
            if let entityType = findEntityType(forKey: key, in: entityTypes) {
                // Value should be an array of entity dictionaries
                guard let entityArray = value as? [[String: Any]] else {
                    print("Warning: '\(key)' is not an array, skipping")
                    continue
                }
                
                // Parse each entity
                for entityDict in entityArray {
                    do {
                        let (entity, relationships) = try parseEntity(
                            from: entityDict,
                            entityType: entityType,
                            entityDefinition: try getEntityDefinition(entityType)
                        )
                        graph.addEntity(entity)
                        
                        // Store relationships for phase 2
                        for (relType, targets) in relationships {
                            pendingRelationships.append((entity.id, relType, targets))
                        }
                    } catch {
                        print("Warning: Failed to parse entity in '\(key)': \(error)")
                        // Continue loading other entities instead of failing completely
                    }
                }
            }
        }
        
        // Phase 2: Add all relationships now that all entities exist
        for (fromId, type, targets) in pendingRelationships {
            for targetId in targets {
                // Verify target entity exists (optional - could skip this check for performance)
                if graph.getEntity(byId: targetId) == nil {
                    print("Warning: Relationship from '\(fromId)' references non-existent entity '\(targetId)'")
                    continue
                }
                
                let relationship = Relationship(
                    type: type,
                    from: fromId,
                    to: targetId
                )
                graph.addRelationship(relationship)
            }
        }
        
        return graph
    }
    
    /// Find the entity type that matches a YAML key (handles pluralization)
    private func findEntityType(forKey key: String, in entityTypes: Dictionary<String, EntityDefinition>.Keys) -> String? {
        let keyLower = key.lowercased()
        
        // Try exact match first (case-insensitive)
        if let match = entityTypes.first(where: { $0.lowercased() == keyLower }) {
            return match
        }
        
        // Try removing 's' for plural (persons -> Person)
        if keyLower.hasSuffix("s") {
            let singular = String(keyLower.dropLast())
            if let match = entityTypes.first(where: { $0.lowercased() == singular }) {
                return match
            }
        }
        
        // Try adding 's' for singular that might be stored as plural
        let plural = keyLower + "s"
        if let match = entityTypes.first(where: { $0.lowercased() == plural }) {
            return match
        }
        
        return nil
    }
    
    /// Parse a single entity from a dictionary
    private func parseEntity(
        from dict: [String: Any],
        entityType: String,
        entityDefinition: EntityDefinition
    ) throws -> (entity: EntityInstance, relationships: [(type: String, targets: [String])]) {
        
        // Extract ID (required)
        guard let idValue = dict["id"] as? String else {
            throw DataError.validationError("Entity of type '\(entityType)' missing required 'id' field")
        }
        
        var properties: [String: Any] = [:]
        var relationshipsData: [(String, [String])] = []
        
        // Separate properties from relationships
        for (key, value) in dict {
            if key == "id" {
                continue
            } else if key == "relationships" {
                if let relDict = value as? [String: Any] {
                    // Extract relationship data for later processing
                    for (relType, relValue) in relDict {
                        var targetIds: [String] = []
                        
                        if let singleId = relValue as? String {
                            targetIds = [singleId]
                        } else if let idArray = relValue as? [String] {
                            targetIds = idArray
                        }
                        
                        if !targetIds.isEmpty {
                            relationshipsData.append((relType, targetIds))
                        }
                    }
                }
            } else {
                properties[key] = value
            }
        }
        
        // Validate properties against schema
        try validateProperties(properties, for: entityDefinition, entityId: idValue)
        
        let entity = EntityInstance(
            id: idValue,
            entityType: entityType,
            properties: properties
        )
        
        return (entity, relationshipsData)
    }
    
    /// Validate properties against entity definition
    private func validateProperties(
        _ properties: [String: Any],
        for definition: EntityDefinition,
        entityId: String
    ) throws {
        
        // Check all required properties are present
        for propertyDef in definition.properties where propertyDef.required {
            guard properties[propertyDef.name] != nil else {
                throw DataError.validationError(
                    "Entity '\(entityId)': Missing required property '\(propertyDef.name)'"
                )
            }
        }
        
        // Validate each property value
        for (propertyName, value) in properties {
            guard let propertyDef = definition.properties.first(where: { $0.name == propertyName }) else {
                // Skip unknown properties (could warn here instead)
                continue
            }
            
            let result = validator.validate(value: value, for: propertyDef)
            if !result.isValid {
                throw DataError.validationError(
                    "Entity '\(entityId)': \(result.errorMessage ?? "Validation failed")"
                )
            }
        }
    }
    
    /// Get entity definition from schema
    private func getEntityDefinition(_ entityType: String) throws -> EntityDefinition {
        guard let definition = schema.entities[entityType] else {
            throw DataError.unknownEntityType(entityType)
        }
        return definition
    }
}

// MARK: - Usage Helper Functions

/// Load both schema and data into a knowledge graph
func loadSchemaAndData(schemaPath: String, dataPath: String) throws -> KnowledgeGraph {
    // Load schema
    let schemaParser = SchemaParser()
    let schema = try schemaParser.parseFromFile(schemaPath)
    
    // Load data into graph
    let dataLoader = DataLoader(schema: schema)
    let graph = try dataLoader.loadFromFile(dataPath)
    
    return graph
}

/// Load from bundle (for iOS/macOS apps)
func loadFromBundle(schemaFile: String = "example_schema", dataFile: String = "sample_data") throws -> KnowledgeGraph {
    // Load schema
    guard let schemaURL = Bundle.main.url(forResource: schemaFile, withExtension: "yaml") else {
        throw DataLoader.DataError.fileNotFound("\(schemaFile).yaml not found in bundle")
    }
    let schemaString = try String(contentsOf: schemaURL, encoding: .utf8)
    let schemaParser = SchemaParser()
    let schema = try schemaParser.parseFromString(schemaString)
    
    // Load data
    guard let dataURL = Bundle.main.url(forResource: dataFile, withExtension: "yaml") else {
        throw DataLoader.DataError.fileNotFound("\(dataFile).yaml not found in bundle")
    }
    let dataString = try String(contentsOf: dataURL, encoding: .utf8)
    let dataLoader = DataLoader(schema: schema)
    let graph = try dataLoader.loadFromString(dataString)
    
    return graph
}

// MARK: - Display Helpers

extension EntityInstance {
    /// Get a display name for the entity
    func displayName() -> String {
        // Try common name properties
        if let firstName = properties["firstName"] as? String,
           let lastName = properties["lastName"] as? String {
            return "\(firstName) \(lastName)"
        }
        if let name = properties["name"] as? String {
            return name
        }
        if let title = properties["title"] as? String {
            return title
        }
        return id
    }
    
    /// Get a formatted description
    func summary() -> String {
        var lines: [String] = []
        lines.append("[\(entityType)] \(displayName())")
        lines.append("ID: \(id)")
        
        // Add a few key properties
        for (key, value) in properties.sorted(by: { $0.key < $1.key }).prefix(5) {
            lines.append("  \(key): \(value)")
        }
        
        return lines.joined(separator: "\n")
    }
}

extension Relationship {
    /// Get a formatted description of the relationship
    func summary(in graph: KnowledgeGraph) -> String {
        let fromName = graph.getEntity(byId: fromEntityId)?.displayName() ?? fromEntityId
        let toName = graph.getEntity(byId: toEntityId)?.displayName() ?? toEntityId
        return "\(fromName) --[\(type)]--> \(toName)"
    }
}

// MARK: - Example Usage

func exampleDataLoading() {
    do {
        // Load schema and data into a unified knowledge graph
        let graph = try loadFromBundle()
        
        print("✅ Knowledge Graph Loaded Successfully!")
        print("Total entities: \(graph.totalEntityCount)")
        print("Total relationships: \(graph.totalRelationshipCount)")
        print("Entity types: \(graph.getAllEntityTypes().joined(separator: ", "))")
        print("Relationship types: \(graph.getAllRelationshipTypes().joined(separator: ", "))")
        print()
        
        // Show statistics by type
        print("--- Entity Counts by Type ---")
        for entityType in graph.getAllEntityTypes() {
            let count = graph.getEntityCount(ofType: entityType)
            print("  \(entityType): \(count)")
        }
        print()
        
        // Show relationship statistics
        print("--- Relationship Statistics ---")
        let relStats = graph.getRelationshipStats()
        for (relType, count) in relStats.sorted(by: { $0.key < $1.key }) {
            print("  \(relType): \(count) relationships")
        }
        print()
        
        // Find a specific entity
        if let sarah = graph.getEntity(byId: "person_001") {
            print("--- Entity Details: \(sarah.displayName()) ---")
            print(sarah.summary())
            print()
            
            // Show degree (number of connections)
            let degree = graph.getDegree(of: sarah.id)
            print("Connections: \(degree.outgoing) outgoing, \(degree.incoming) incoming, \(degree.total) total")
            print()
            
            // Show all outgoing relationships
            print("Outgoing Relationships:")
            let outgoing = graph.getOutgoingRelationships(from: sarah.id)
            for rel in outgoing {
                print("  • \(rel.summary(in: graph))")
            }
            print()
            
            // Show all incoming relationships
            print("Incoming Relationships:")
            let incoming = graph.getIncomingRelationships(to: sarah.id)
            for rel in incoming {
                print("  • \(rel.summary(in: graph))")
            }
            print()
        }
        
        // Query entities by property
        print("--- Query: All Managers ---")
        let managers = graph.query(entityType: "Person", propertyName: "role", propertyValue: "Manager")
        for manager in managers {
            print("  • \(manager.displayName())")
        }
        print()
        
        // Get all projects and their status
        print("--- All Projects ---")
        let projects = graph.getEntities(ofType: "Project")
        for project in projects {
            if let title = project.properties["title"] as? String,
               let status = project.properties["status"] as? String {
                print("  • [\(status)] \(title)")
            }
        }
        print()
        
        // Show incoming relationships (who references this entity)
        if let techCorp = graph.getEntity(byId: "org_001") {
            print("--- Who Works At \(techCorp.displayName())? ---")
            let employees = graph.getRelatingEntities(to: "org_001", relationshipType: "worksFor")
            for employee in employees {
                print("  • \(employee.displayName())")
            }
            print()
        }
        
        // Traverse relationships efficiently
        print("--- People Sarah Knows (and their organizations) ---")
        let sarahsConnections = graph.getRelatedEntities(from: "person_001", relationshipType: "knows")
        for person in sarahsConnections {
            let personName = person.displayName()
            
            // Find where they work using relationships
            let worksForRels = graph.getOutgoingRelationships(from: person.id, ofType: "worksFor")
            if let firstRel = worksForRels.first,
               let org = graph.getEntity(byId: firstRel.toEntityId),
               let orgName = org.properties["name"] as? String {
                print("  • \(personName) @ \(orgName)")
            } else {
                print("  • \(personName)")
            }
        }
        print()
        
        // Most connected entities
        print("--- Most Connected Entities ---")
        let topEntities = graph.getMostConnectedEntities(limit: 5)
        for (entity, degree) in topEntities {
            print("  • \(entity.displayName()): \(degree) connections")
        }
        print()
        
        // Find path between entities
        if let paths = graph.findPath(from: "person_007", to: "org_003", maxDepth: 3),
           let path = paths.first {
            print("--- Path from person_007 to org_003 ---")
            var current = "person_007"
            for rel in path {
                if let entity = graph.getEntity(byId: current) {
                    print("  \(entity.displayName())")
                }
                print("    --[\(rel.type)]-->")
                current = rel.toEntityId
            }
            if let final = graph.getEntity(byId: current) {
                print("  \(final.displayName())")
            }
        }
        
    } catch {
        print("❌ Error: \(error)")
    }
}

// MARK: - Advanced Query Examples

/// Example: Find all employees of a specific organization
func findEmployees(ofOrganization orgId: String, in graph: KnowledgeGraph) -> [EntityInstance] {
    return graph.getRelatingEntities(to: orgId, relationshipType: "worksFor")
}

/// Example: Find all projects assigned to a person
func findProjects(assignedTo personId: String, in graph: KnowledgeGraph) -> [EntityInstance] {
    return graph.getRelatingEntities(to: personId, relationshipType: "assignedTo")
}

/// Example: Get the organizational hierarchy (managers and their reports)
func getOrganizationalHierarchy(in graph: KnowledgeGraph) {
    let managers = graph.query(entityType: "Person", propertyName: "role", propertyValue: "Manager")
    
    print("--- Organizational Hierarchy ---")
    for manager in managers {
        print("\(manager.displayName()) (Manager)")
        
        // Find people they manage (people who have managedBy relationship to this manager)
        let reports = graph.getRelatingEntities(to: manager.id, relationshipType: "managedBy")
        
        for report in reports {
            print("  ├─ \(report.displayName())")
        }
    }
}

/// Example: Find collaboration network (people working on same projects)
func findCollaborators(for personId: String, in graph: KnowledgeGraph) -> Set<String> {
    var collaborators = Set<String>()
    
    // Find projects this person is assigned to
    let projects = findProjects(assignedTo: personId, in: graph)
    
    // Find other people on those projects
    for project in projects {
        let assignedPeople = graph.getRelatingEntities(to: project.id, relationshipType: "assignedTo")
        for person in assignedPeople where person.id != personId {
            collaborators.insert(person.id)
        }
    }
    
    return collaborators
}

/// Example: Find all "knows" relationships
func analyzeKnowsNetwork(in graph: KnowledgeGraph) {
    let knowsRels = graph.getRelationships(ofType: "knows")
    
    print("--- 'Knows' Network Analysis ---")
    print("Total 'knows' relationships: \(knowsRels.count)")
    
    // Find mutual relationships
    var mutualCount = 0
    for rel in knowsRels {
        if graph.hasRelationship(from: rel.toEntityId, to: rel.fromEntityId, ofType: "knows") {
            mutualCount += 1
        }
    }
    print("Mutual 'knows' relationships: \(mutualCount / 2)")  // Divide by 2 since we count each pair twice
}

// Uncomment to run
// exampleDataLoading()
