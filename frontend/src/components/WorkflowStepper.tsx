import React from 'react';
import { type ReconciliationStep } from '../types/reconciliation';

interface WorkflowStepperProps {
  currentStep: ReconciliationStep;
}

export const WorkflowStepper: React.FC<WorkflowStepperProps> = ({ currentStep }) => {
  const steps = [
    {
      number: 1 as ReconciliationStep,
      code: '01',
      title: 'Source files',
      subtitle: currentStep === 1 ? 'Current step' : 'Complete',
      showChevron: true,
    },
    {
      number: 2 as ReconciliationStep,
      code: '02',
      title: 'Automatic matching',
      subtitle: currentStep === 2 ? 'Current step' : 'Uses predefined business rules',
      showChevron: true,
    },
    {
      number: 3 as ReconciliationStep,
      code: '03',
      title: 'Results',
      subtitle: currentStep === 3 ? 'Current step' : 'Review and export',
      showChevron: false,
    },
  ];

  return (
    <div className="stepper" role="list">
      {steps.map((step) => {
        const isActive = step.number === currentStep;
        return (
          <div
            key={step.number}
            role="listitem"
            className={`step-item ${isActive ? 'active' : ''}`}
            aria-current={isActive ? 'step' : undefined}
          >
            <div className="step-left">
              <div className="step-badge">{step.code}</div>
              <div>
                <p className="step-title">{step.title}</p>
                <p className="step-subtitle">{step.subtitle}</p>
              </div>
            </div>
            {step.showChevron && <span className="step-chevron">&rsaquo;</span>}
          </div>
        );
      })}
    </div>
  );
};