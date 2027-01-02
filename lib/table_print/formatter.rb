module TablePrint
  class TimeFormatter
    def initialize(time_format=nil)
      @format = time_format
      @format ||= TablePrint::Config.time_format
    end

    def format(value)
      return value unless value.is_a? Time
      value.strftime @format
    end
  end

  class NoNewlineFormatter
    def format(value)
      value.to_s.gsub(/\r\n/, "\n").gsub(/\n/, " ")
    end
  end

  class FixedWidthFormatter
    attr_accessor :width

    def initialize(width)
      self.width = width
    end

    def format(value)
      value = truncate(value)
      value + " " * (width - length(value))
    end

    private
    def truncate(value)
      return "" unless value

      value = value.to_s
      return value unless length(value) > width
      return first(value, width) if width < 4 # no room for the ellipsis

      "#{first(value, width - 3)}..."
    end

    # as much of the start of the string as fits in the given room
    def first(str, room)
      return str[0, room] unless TablePrint::Config.multibyte

      str.each_char.take_while { |c| (room -= length(c)) >= 0 }.join
    end

    def length(str)
      if TablePrint::Config.multibyte
        str.each_char.collect{|c| c.bytesize == 1 ? 1 : 2}.inject(0, &:+)
      else
        str.length
      end
    end
  end
end
