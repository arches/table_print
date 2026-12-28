module TablePrint
  class Fingerprinter
    def lift(columns, object)
      @column_names_by_display_method = {}
      columns.each { |c| @column_names_by_display_method[c.display_method] = c.name }

      column_hash = display_methods_to_nested_hash(columns.collect(&:display_method))

      hash_to_rows("", column_hash, object)
    end

    def hash_to_rows(prefix, hash, objects)
      rows = []



      # convert each object into its own row
      Array(objects).each do |target|
        row = populate_row(prefix, hash, target)
        rows << row

        # make a group and recurse for the columns we don't handle
        groups = create_child_group(prefix, hash, target)
        row.add_children(groups) unless groups.all? {|g| g.children.empty?}
      end

      rows
    end

    def populate_row(prefix, hash, target)
      row = TablePrint::Row.new()

      # populate a row with the columns we handle
      cells = {}
      handleable_columns(hash).each do |method|
        display_method = (prefix == "" ? method : "#{prefix}.#{method}")
        if MISSING_ASSOCIATION.equal?(target)
          cell_value = TablePrint::Config.unreachable_value
        elsif method.is_a? Proc
          cell_value = method.call(target)
        elsif target.is_a? Hash and target.keys.include? method.to_sym
          cell_value = target[method.to_sym]
        elsif target.is_a? Hash and target.keys.include? method
          cell_value = target[method]
        elsif target.respond_to? method
          cell_value ||= target.send(method)
        else
          cell_value = TablePrint::Config.unreachable_value
        end
        cells[@column_names_by_display_method[display_method]] = cell_value
      end

      row.set_cell_values(cells)
    end

    def create_child_group(prefix, hash, target)
      passable_columns(hash).collect do |name|
        recursing_prefix = "#{prefix}#{'.' unless prefix == ''}#{name}"
        group = RowGroup.new
        group.add_children hash_to_rows(recursing_prefix, hash[name], association(target, name))
        group
      end
    end

    def handleable_columns(hash)
      # get the keys where the value is an empty hash
      hash.select { |k, v| v == {} }.collect { |k, v| k }
    end

    def passable_columns(hash)
      # get the keys where the value is not an empty hash
      hash.select { |k, v| v != {} }.collect { |k, v| k }
    end

    def display_methods_to_nested_hash(display_methods)
      extended_hash = {}.extend TablePrint::HashExtensions::ConstructiveMerge

      # turn each column chain into a nested hash and add it to the output
      display_methods.inject(extended_hash) do |hash, display_method|
        hash.constructive_merge!(display_method_to_nested_hash(display_method))
      end
    end

    def display_method_to_nested_hash(display_method)
      hash = {}

      return {display_method => {}} if display_method.is_a? Proc

      display_method.split(".").inject(hash) do |hash_level, method|
        hash_level[method] ||= {}
      end
      hash
    end

    private

    # A missing reader needs a row for its columns, unlike a reader returning nil or [].
    MISSING_ASSOCIATION = Object.new.freeze
    private_constant :MISSING_ASSOCIATION

    def association(target, name)
      return MISSING_ASSOCIATION if MISSING_ASSOCIATION.equal?(target)

      # A proxy may supply a value through method_missing without advertising it.
      child = target.send(name)
      # OpenStruct returns nil for both an absent attribute and an explicit nil.
      return MISSING_ASSOCIATION if nil.equal?(child) && !target.respond_to?(name, true)
      child
    rescue NoMethodError => error
      raise if target.respond_to?(name, true)
      # Don't silently discard a present key. Nested hash lookups are unsupported.
      raise if target.is_a?(Hash) && (target.key?(name) || target.key?(name.to_sym))
      raise unless missing_reader?(error, target, name)
      MISSING_ASSOCIATION
    end

    def missing_reader?(error, target, name)
      error.name.to_s == name && error.receiver.equal?(target)
    rescue ArgumentError
      false # A manually raised NoMethodError may have no receiver.
    end
  end
end
