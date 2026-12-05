module Crier
  class Notification < ActiveRecord::Base
    self.table_name = 'crier_notifications'

    if ActiveRecord::VERSION::MAJOR <= 4
      belongs_to :crier, :class_name => 'User'
    else
      belongs_to :crier, :class_name => 'User', :optional => true
    end
    belongs_to :subject, :polymorphic => true

    has_many :listenings, :dependent => :delete_all
    has_many :audience, :through => :listenings, :source => :user # If any, this constitutes a private audience for this notification

    store :metadata

    scope :by,       lambda {|user| where(:crier_id => user) }
    # Public notifications, and private ones whose audience includes the user. The audience is
    # matched with a subquery rather than a join: a join pairs every notification with every
    # listener before any of them can be ruled out, and returns a public notification once per
    # listener.
    scope :heard_by, lambda {|user| where(:private => false).or(where(:id => Listening.where(:user_id => user.id).select(:notification_id))) }
    scope :about,    lambda {|subject| where(:subject_id => subject.id, :subject_type => subject.class.name) }
    scope :in_scope, lambda {|scope| where(:scope => scope) }

    before_save :set_privacy

    # Shortcut for creating a private audience for this notification
    def to(audience)
      self.update_column(:private, true)
      self.audience = (self.audience + Array(audience)).uniq

      return self
    end

    def to_others(audience)
      to(Array(audience) - [crier])
    end

    private

    def set_privacy
      self.private = audience.present? unless private_changed?
    end
  end
end
