require "spec_helper"

describe Crier::Notification do
  describe "#valid?" do
    let(:subject) { Subject.create!(title: "Subject") }

    it "should be valid without a user" do
      notification = Crier::Notification.create!(subject: subject)
      expect(notification.valid?).to be_truthy
    end

    it "should be valid with a user" do
      crier = User.create!
      notification = Crier::Notification.create!(subject: subject, crier: crier)
      expect(notification.valid?).to be_truthy
    end
  end

  describe "#to_others" do
    let(:other_user) { User.create! }

    it "causes audience to include the given user when the notification has a crier" do
      crier = User.create!
      notification = Crier::Notification.create!(subject: subject, crier: crier).to_others(other_user)
      expect(notification.audience).to match_array([other_user])
    end

    it "causes audience to include the given user when the notification has no crier" do
      notification = Crier::Notification.create!(subject: subject).to_others(other_user)
      expect(notification.audience).to match_array([other_user])
    end
  end

  describe ".heard_by" do
    let(:user) { User.create! }
    let(:other_user) { User.create! }

    # The suite shares one database and rolls nothing back
    before do
      Crier::Listening.delete_all
      Crier::Notification.delete_all
    end

    it "returns a public notification" do
      notification = Crier::Notification.create!
      expect(Crier::Notification.heard_by(user)).to eq([notification])
    end

    it "returns a private notification whose audience includes the user" do
      notification = Crier::Notification.create!.to([user, other_user])
      expect(Crier::Notification.heard_by(user)).to eq([notification])
    end

    it "does not return a private notification whose audience excludes the user" do
      Crier::Notification.create!.to(other_user)
      expect(Crier::Notification.heard_by(user)).to be_empty
    end

    it "does not return a private notification with no audience" do
      Crier::Notification.create!(:private => true)
      expect(Crier::Notification.heard_by(user)).to be_empty
    end

    it "returns a public notification once however many listeners it has" do
      notification = Crier::Notification.create!
      [user, other_user].each { |listener| Crier::Listening.create!(:notification => notification, :user => listener) }
      expect(Crier::Notification.heard_by(user)).to eq([notification])
    end

    it "keeps its conditions together when chained with another scope" do
      Crier::Notification.create!(:scope => "elsewhere")
      expect(Crier::Notification.in_scope("here").heard_by(user)).to be_empty
    end
  end

  describe "#about" do
    let(:subject) { Subject.create!(title: "Subject") }

    it "returns notifications with a matching subject" do
      notification = Crier::Notification.create!(subject: subject)
      expect(Crier::Notification.about(subject)).to include(notification)
    end

    it "does not returns notifications without a matching subject" do
      notification = Crier::Notification.create!(subject: Subject.create!(title: "Other subject"))
      expect(Crier::Notification.about(subject)).not_to include(notification)
    end
  end

  describe '#save' do
    subject { Crier::Notification.new }

    it 'makes the notification private if an audience is given' do
      subject.audience = [User.create!]
      subject.save!
      expect(subject).to be_private
    end

    it 'does not make the notification private if no audience is given' do
      subject.audience = []
      subject.save!
      expect(subject).not_to be_private
    end

    it 'makes the notification private if no audience is given but the `private` attribute is set to true' do
      subject.private = true
      subject.audience = []
      subject.save!
      expect(subject).to be_private
    end

    it 'makes the notification private if an audience is given and the `private` attribute is set to false' do
      subject.audience = [User.create!]
      subject.private = false
      subject.save!
      expect(subject).to be_private
    end
  end
end
